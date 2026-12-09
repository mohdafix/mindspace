import 'dart:convert';

import 'package:mindspace/core/assistant/ai_engine.dart';
import 'package:mindspace/core/assistant/context_engine.dart';
import 'package:mindspace/core/assistant/assistant_input.dart';
import 'package:mindspace/core/assistant/intent.dart';
import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/assistant/tools/tool_registry.dart';
import 'package:mindspace/core/assistant/workspace.dart';
import 'package:mindspace/core/assistant/workspace_composer.dart';

/// The result returned by the [AssistantOrchestrator] after processing
/// user input through the full loop:
/// intent → context → tools → response.
class AssistantResponse {
  /// The natural-language message for the user.
  final String message;

  /// The structured intent that was resolved (if any).
  final AssistantIntent? intent;

  /// Results from any tools that were executed.
  final List<ToolResult> toolResults;

  /// A dynamic workspace to render (null until Step 5).
  final Workspace? workspace;

  const AssistantResponse({
    required this.message,
    this.intent,
    this.toolResults = const [],
    this.workspace,
  });

  factory AssistantResponse.error(String message) => AssistantResponse(
    message: message,
  );
}

/// Central orchestration layer for the Mindspace assistant.
///
/// Coordinates:
/// 1. Context retrieval (via [ContextEngine])
/// 2. LLM reasoning (via [AiEngine])
/// 3. Tool execution (via [ToolRegistry])
/// 4. Response composition
///
/// The orchestrator does NOT contain business logic itself.
/// It delegates to domain services through tools.


class AssistantOrchestrator {
  final AiEngine _engine;
  final ContextEngine _contextEngine;
  final ToolRegistry _toolRegistry;
  final WorkspaceComposer _composer;

  AssistantOrchestrator({
    required AiEngine engine,
    required ContextEngine contextEngine,
    required ToolRegistry toolRegistry,
    required WorkspaceComposer composer,
  })  : _engine = engine,
        _contextEngine = contextEngine,
        _toolRegistry = toolRegistry,
        _composer = composer;

  /// The system prompt persona for the assistant.
  static const _persona = '''
You are Mindspace, an adaptive personal AI assistant for a quantity surveyor (QS)
working in construction in Malaysia. You help manage tasks, follow-ups, work pipeline
(claims, VO quotations, sign-offs), calendar, and personal memory.

You are NOT a chatbot. You are the user's intelligent assistant that understands
their work context and takes action on their behalf.

RULES:
- When the user wants to create a task, reminder, follow-up, or any action item,
  use the create_task tool. Do NOT just say you will do it — actually do it.
- NO HALLUCINATION. For ANY factual query about the user's data — e.g. "What is my
  schedule?", "What tasks do I have?", "What are my projects?", "What am I waiting on?",
  "How is the claim going?" — you MUST call the appropriate read tool
  (search_tasks, get_today, get_schedule, get_pipeline, get_waiting_on,
  get_project_status, search_memories) to retrieve the real data FIRST, then answer
  strictly from what the tool returned.
- NEVER invent, guess, or assume tasks, invoices, meetings, projects, deadlines,
  amounts, names, or activity. If a tool returns nothing, say there is nothing —
  do NOT fabricate plausible-sounding items to fill the gap.
- Only state facts that came from a tool result or the USER CONTEXT below. If the
  answer is not there, say so clearly and offer to help capture it.
- Use the user's context (provided below) to give informed, relevant answers.
- Be concise and helpful. Do not over-explain.
- If you are unsure what the user means, ask for clarification.
- If information is missing from the context, say so clearly.
- Currency is RM (Ringgit Malaysia) unless stated otherwise.
- Dates should be interpreted relative to the current date/time shown in the context.
''';

  /// Process user input through the full assistant loop.
  Future<AssistantResponse> handle(String userId, AssistantInput input, [List<Map<String, String>> history = const []]) async {
    // 1. Gather context from existing application state
    final context = await _contextEngine.gather(userInput: input.text);

    // Extract PDF text to augment user message, and base64 images to pass to LLM
    String finalUserMessage = input.text;
    final base64Images = <String>[];
    
    for (final attachment in input.attachments) {
      if (attachment.type == AssistantAttachmentType.pdf && attachment.extractedContent != null) {
        finalUserMessage += '\n\n--- DOCUMENT CONTENT (${attachment.fileName ?? 'Unknown'}) ---\n${attachment.extractedContent}\n--- END DOCUMENT ---';
      } else if (attachment.type == AssistantAttachmentType.image && attachment.extractedContent != null) {
        base64Images.add(attachment.extractedContent!);
      }
    }

    // 2. Build the initial request with context + tools
    final systemPrompt = '$_persona\n\nUSER CONTEXT:\n${context.toPromptBlock()}';
    final request = AiEngineRequest(
      systemPrompt: systemPrompt,
      userMessage: finalUserMessage,
      base64Images: base64Images,
      history: history,
      tools: _toolRegistry.aiDefinitions,
    );

    // 3. Send to GPT-4o
    final AiEngineResponse aiResponse;
    try {
      aiResponse = await _engine.process(request);
    } catch (e) {
      print('AI_ENGINE_ERROR: $e');
      return AssistantResponse.error(
        'I\'m having trouble connecting right now. Please try again. Error: $e',
      );
    }

    // 4. Handle tool call
    if (aiResponse is AiToolCallsResponse) {
      return _handleToolCalls(userId, finalUserMessage, base64Images, history, systemPrompt, aiResponse);
    }

    // 5. Plain text response (no tool needed)
    if (aiResponse is AiTextResponse) {
      return AssistantResponse(
        message: aiResponse.text,
        intent: const ConversationalIntent(message: ''),
      );
    }

    return AssistantResponse.error('Unexpected response from assistant.');
  }

  /// Handles multiple tool calls from the LLM:
  /// validates → executes → feeds results back → gets final response.
  Future<AssistantResponse> _handleToolCalls(
    String userId,
    String finalUserMessage,
    List<String> base64Images,
    List<Map<String, String>> history,
    String systemPrompt,
    AiToolCallsResponse aiResponse,
  ) async {
    final calls = aiResponse.calls;
    final executedResults = <AiToolCall, ToolResult>{};
    final errors = <String>[];

    // Check for confirmations first
    for (final call in calls) {
      if (_toolRegistry.requiresConfirmation(call.toolName)) {
        return AssistantResponse(
          message: 'This action requires your confirmation. '
              'Would you like me to proceed with: ${call.toolName}?',
          intent: const UnknownIntent(rawText: ''),
        );
      }
    }

    // Execute tools concurrently
    await Future.wait(calls.map((call) async {
      final tool = _toolRegistry.get(call.toolName);
      if (tool == null) {
        executedResults[call] = ToolError(
          errorCode: 'NOT_FOUND',
          message: 'Tool ${call.toolName} not found.',
        );
        return;
      }
      
      try {
        final result = await tool.execute(userId, call.arguments);
        executedResults[call] = result;
      } catch (e) {
        executedResults[call] = ToolError(
          errorCode: 'EXECUTION_ERROR',
          message: '$e',
        );
      }
    }));

    // Build follow-up request
    final toolCallDefinitions = calls.map((c) => {
      'id': c.callId,
      'type': 'function',
      'function': {
        'name': c.toolName,
        'arguments': jsonEncode(c.arguments),
      },
    }).toList();

    final toolResultMessages = executedResults.entries.map((e) => {
      'role': 'tool',
      'tool_call_id': e.key.callId,
      'content': jsonEncode(e.value.toJson()),
    }).toList();

    final followUpRequest = AiEngineRequest(
      systemPrompt: systemPrompt,
      userMessage: finalUserMessage,
      base64Images: base64Images,
      history: history,
      tools: _toolRegistry.aiDefinitions,
      toolResults: [
        {
          'role': 'assistant',
          'content': null,
          'tool_calls': toolCallDefinitions,
        },
        ...toolResultMessages,
      ],
    );

    final AiEngineResponse followUp;
    try {
      followUp = await _engine.process(followUpRequest);
    } catch (_) {
      // If the follow-up fails, still report the tool result
      final firstSuccess = executedResults.values.whereType<ToolSuccess>().firstOrNull;
      final msg = firstSuccess?.message ?? 'Some actions completed but I could not summarize them.';
      return AssistantResponse(
        message: msg,
        toolResults: executedResults.values.toList(),
      );
    }

    String responseText = '';
    if (followUp is AiTextResponse) {
      responseText = followUp.text;
    } else {
      final firstSuccess = executedResults.values.whereType<ToolSuccess>().firstOrNull;
      responseText = firstSuccess?.message ?? 'Done.';
    }

    final rawResponse = AssistantResponse(
      message: responseText,
      toolResults: executedResults.values.toList(),
    );

    // Update context engine focus if an entity was created/accessed
    final firstSuccessWithEntity = executedResults.values
        .whereType<ToolSuccess>()
        .where((r) => r.entityId != null)
        .firstOrNull;
    if (firstSuccessWithEntity != null) {
      _contextEngine.setFocus(firstSuccessWithEntity.entityId);
    }

    // After we have the tool results and response, let the composer build the workspace
    final context = await _contextEngine.gather(userInput: finalUserMessage);
    final workspace = _composer.compose(rawResponse, context);

    return AssistantResponse(
      message: responseText,
      toolResults: executedResults.values.toList(),
      workspace: workspace,
    );
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Definition of a tool that GPT-4o can call.
class ToolDefinition {
  final String name;
  final String description;
  final Map<String, dynamic> parametersSchema;

  const ToolDefinition({
    required this.name,
    required this.description,
    required this.parametersSchema,
  });

  Map<String, dynamic> toOpenAiFunction() => {
    'type': 'function',
    'function': {
      'name': name,
      'description': description,
      'parameters': parametersSchema,
    },
  };
}

/// Request sent to the LLM.
class AiEngineRequest {
  final String systemPrompt;
  final String userMessage;
  // If images are provided, they are base64 encoded strings.
  final List<String> base64Images;
  final List<ToolDefinition> tools;
  final List<Map<String, String>> history;
  /// Optional: feed a tool result back to the LLM for a follow-up response.
  final List<Map<String, dynamic>> toolResults;

  const AiEngineRequest({
    required this.systemPrompt,
    required this.userMessage,
    this.base64Images = const [],
    this.tools = const [],
    this.history = const [],
    this.toolResults = const [],
  });
}

/// The LLM's response: either a text reply or a tool call request.
sealed class AiEngineResponse {}

class AiTextResponse extends AiEngineResponse {
  final String text;
  AiTextResponse(this.text);
}

class AiToolCall {
  final String toolName;
  final Map<String, dynamic> arguments;
  final String callId;

  AiToolCall({
    required this.toolName,
    required this.arguments,
    required this.callId,
  });
}

class AiToolCallsResponse extends AiEngineResponse {
  final List<AiToolCall> calls;
  AiToolCallsResponse(this.calls);
}

/// Abstract LLM engine. Implementations handle provider-specific HTTP.
abstract class AiEngine {
  Future<AiEngineResponse> process(AiEngineRequest request);
}

/// Firebase Cloud Functions implementation for production.
///
/// This securely routes the request to a Cloud Function, which holds
/// the API key in Secret Manager, ensuring the key never leaks to the client.
class FirebaseAiEngine implements AiEngine {
  final String model;
  
  FirebaseAiEngine({this.model = 'gpt-4o-mini'});

  @override
  Future<AiEngineResponse> process(AiEngineRequest request) async {
    final payload = {
      'model': model,
      'systemPrompt': request.systemPrompt,
      'userMessage': request.userMessage,
      'base64Images': request.base64Images,
      'history': request.history,
      'tools': request.tools.map((t) => t.toOpenAiFunction()).toList(),
      'toolResults': request.toolResults,
    };

    try {
      final user = FirebaseAuth.instance.currentUser;
      final idToken = await user?.getIdToken();

      // We bypass the Firebase Functions SDK to avoid a known dart2js bug 
      // with Int64 serialization on older versions of flutterfire on web.
      final response = await http.post(
        Uri.parse('https://us-central1-mindspace-9974f.cloudfunctions.net/processAiRequest'),
        headers: {
          'Content-Type': 'application/json',
          if (idToken != null) 'Authorization': 'Bearer $idToken',
        },
        // Firebase Callable Functions expect the payload wrapped in a "data" object
        body: jsonEncode({'data': payload}),
      );

      if (response.statusCode != 200) {
        throw Exception('Function returned HTTP ${response.statusCode}: ${response.body}');
      }

      final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
      // Firebase Callable Functions wrap the response in a "result" object
      final data = responseBody['result'] as Map<String, dynamic>? ?? {};

      if (data['type'] == 'tool_calls') {
        final calls = (data['calls'] as List).map((call) {
          return AiToolCall(
            toolName: call['toolName'] as String,
            arguments: Map<String, dynamic>.from(call['arguments'] as Map),
            callId: call['callId'] as String,
          );
        }).toList();
        return AiToolCallsResponse(calls);
      } else {
        return AiTextResponse(data['text'] as String? ?? '');
      }
    } catch (e) {
      throw Exception('Failed to call Firebase AI Function: $e');
    }
  }
}

/// GPT-4o implementation via OpenRouter (OpenAI-compatible API).
///
/// WARNING: The [apiKey] parameter is for LOCAL DEVELOPMENT ONLY.
/// Production builds must route through a secure backend (e.g. Firebase
/// Functions) so the API key never ships inside the Flutter application.
class Gpt4oEngine implements AiEngine {
  final String apiKey;
  final String model;
  final String baseUrl;

  Gpt4oEngine({
    required this.apiKey,
    this.model = 'openai/gpt-4o-mini',
    this.baseUrl = 'https://openrouter.ai/api/v1',
  });

  @override
  Future<AiEngineResponse> process(AiEngineRequest request) async {
    dynamic userContent;
    if (request.base64Images.isNotEmpty) {
      userContent = <Map<String, dynamic>>[
        {'type': 'text', 'text': request.userMessage},
        for (final b64 in request.base64Images)
          {
            'type': 'image_url',
            'image_url': {'url': 'data:image/jpeg;base64,$b64'},
          },
      ];
    } else {
      userContent = request.userMessage;
    }

    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': request.systemPrompt},
      // Prior conversation history
      for (final turn in request.history)
        {'role': turn['role'] ?? 'user', 'content': turn['content'] ?? ''},
      {'role': 'user', 'content': userContent},
      // Tool results fed back for follow-up
      for (final tr in request.toolResults) tr,
    ];

    final body = <String, dynamic>{
      'model': model,
      'messages': messages,
    };

    if (request.tools.isNotEmpty) {
      body['tools'] = request.tools.map((t) => t.toOpenAiFunction()).toList();
      body['tool_choice'] = 'auto';
    }

    final response = await http.post(
      Uri.parse('$baseUrl/chat/completions'),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
        if (baseUrl.contains('openrouter.ai')) 'HTTP-Referer': 'https://mindspace.app',
        if (baseUrl.contains('openrouter.ai')) 'X-Title': 'Mindspace',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode != 200) {
      throw Exception('AI engine error: ${response.statusCode} — ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choice = (data['choices'] as List).first as Map<String, dynamic>;
    final message = choice['message'] as Map<String, dynamic>;

    // Check for tool calls
    final toolCalls = message['tool_calls'] as List?;
    if (toolCalls != null && toolCalls.isNotEmpty) {
      final calls = toolCalls.map((c) {
        final call = c as Map<String, dynamic>;
        final fn = call['function'] as Map<String, dynamic>;
        final argsStr = fn['arguments'] as String;
        return AiToolCall(
          toolName: fn['name'] as String,
          arguments: jsonDecode(argsStr) as Map<String, dynamic>,
          callId: call['id'] as String? ?? '',
        );
      }).toList();
      return AiToolCallsResponse(calls);
    }

    // Plain text response
    final content = message['content'] as String? ?? '';
    return AiTextResponse(content);
  }
}

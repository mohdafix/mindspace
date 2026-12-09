import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/core/assistant/assistant_input.dart';
import 'package:mindspace/core/assistant/ai_engine.dart';
import 'package:mindspace/core/assistant/context_engine.dart';
import 'package:mindspace/core/assistant/orchestrator.dart';
import 'package:mindspace/core/assistant/tools/tool_registry.dart';
import 'package:mindspace/core/assistant/workspace_composer.dart';
import 'package:mindspace/core/assistant/intent.dart';

class FakeAiEngine implements AiEngine {
  AiEngineRequest? lastRequest;

  @override
  Future<AiEngineResponse> process(AiEngineRequest request) async {
    lastRequest = request;
    return AiTextResponse("Mock response");
  }
}

class FakeContextEngine implements ContextEngine {
  @override
  Future<AssistantContext> gather({String? userInput}) async {
    return AssistantContext(
      now: DateTime(2026, 1, 1),
      todayTasks: [],
      overdueTasks: [],
      recentMemories: [],
    );
  }

  @override
  void clearFocus() {}

  @override
  void setFocus(String? focus) {}
}

void main() {
  group('Multimodal Assistant Orchestrator Tests', () {
    late FakeAiEngine fakeEngine;
    late AssistantOrchestrator orchestrator;

    setUp(() {
      fakeEngine = FakeAiEngine();
      orchestrator = AssistantOrchestrator(
        engine: fakeEngine,
        contextEngine: FakeContextEngine(),
        toolRegistry: ToolRegistry(),
        composer: WorkspaceComposer(),
      );
    });

    test('Text input is passed as text', () async {
      final input = AssistantInput(text: 'Hello world');
      await orchestrator.handle('user-1', input);
      
      expect(fakeEngine.lastRequest!.userMessage, 'Hello world');
      expect(fakeEngine.lastRequest!.base64Images, isEmpty);
    });

    test('Image input passes base64 to engine', () async {
      final input = AssistantInput(
        text: 'What is this?',
        attachments: [
          AssistantAttachment(
            file: File('dummy.jpg'),
            type: AssistantAttachmentType.image,
            extractedContent: 'base64-encoded-image-data',
          )
        ],
      );
      
      await orchestrator.handle('user-1', input);
      
      expect(fakeEngine.lastRequest!.userMessage, 'What is this?');
      expect(fakeEngine.lastRequest!.base64Images, ['base64-encoded-image-data']);
    });

    test('PDF input extracts text and appends to user message', () async {
      final input = AssistantInput(
        text: 'Summarise this',
        attachments: [
          AssistantAttachment(
            file: File('dummy.pdf'),
            type: AssistantAttachmentType.pdf,
            fileName: 'quotation.pdf',
            extractedContent: 'Total amount: RM 5000',
          )
        ],
      );
      
      await orchestrator.handle('user-1', input);
      
      expect(fakeEngine.lastRequest!.userMessage, contains('Summarise this'));
      expect(fakeEngine.lastRequest!.userMessage, contains('DOCUMENT CONTENT (quotation.pdf)'));
      expect(fakeEngine.lastRequest!.userMessage, contains('Total amount: RM 5000'));
      expect(fakeEngine.lastRequest!.base64Images, isEmpty);
    });
    
    test('Mixed input', () async {
      final input = AssistantInput(
        text: 'Review these',
        attachments: [
          AssistantAttachment(
            file: File('dummy.pdf'),
            type: AssistantAttachmentType.pdf,
            extractedContent: 'PDF text',
          ),
          AssistantAttachment(
            file: File('dummy.jpg'),
            type: AssistantAttachmentType.image,
            extractedContent: 'image-data',
          )
        ],
      );
      
      await orchestrator.handle('user-1', input);
      
      expect(fakeEngine.lastRequest!.userMessage, contains('Review these'));
      expect(fakeEngine.lastRequest!.userMessage, contains('PDF text'));
      expect(fakeEngine.lastRequest!.base64Images, ['image-data']);
    });
  });
}

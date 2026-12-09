import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/assistant/assistant_input.dart';
import 'package:mindspace/core/assistant/ai_engine.dart';
import 'package:mindspace/core/assistant/context_engine.dart';
import 'package:mindspace/core/assistant/orchestrator.dart';
import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/assistant/tools/tool_registry.dart';
import 'package:mindspace/core/assistant/tools/create_task_tool.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/repositories/task_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/core/assistant/workspace_composer.dart';


class MockAiEngine implements AiEngine {
  AiEngineResponse? nextResponse;
  AiEngineRequest? lastRequest;

  @override
  Future<AiEngineResponse> process(AiEngineRequest request) async {
    lastRequest = request;
    if (nextResponse != null) {
      final resp = nextResponse!;
      nextResponse = null;
      return resp;
    }
    return AiTextResponse('Mock confirmation message');
  }
}

class FakeFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class MockTaskRepository extends TaskRepository {
  MockTaskRepository() : super(firestore: FakeFirestore());
  
  final List<Task> tasks = [];
  bool shouldFail = false;

  @override
  Future<String> createTask(String userId, Task task) async {
    if (shouldFail) throw Exception('Firestore failure');
    final t = task.copyWith(id: 'task_${tasks.length + 1}');
    tasks.add(t);
    return t.id;
  }
}

class MockContextEngine extends ContextEngine {
  MockContextEngine(super.ref);

  @override
  Future<AssistantContext> gather({String? userInput}) async {
    return AssistantContext(now: DateTime(2026, 9, 13, 19, 0));
  }
}

final dummyRefProvider = Provider((ref) => ref);

void main() {
  late MockAiEngine mockEngine;
  late MockTaskRepository mockRepo;
  late MockContextEngine mockContextEngine;
  late ToolRegistry toolRegistry;
  late AssistantOrchestrator orchestrator;

  setUp(() {
    mockEngine = MockAiEngine();
    mockRepo = MockTaskRepository();
    
    final container = ProviderContainer();
    final ref = container.read(dummyRefProvider);
    mockContextEngine = MockContextEngine(ref);

    toolRegistry = ToolRegistry();
    toolRegistry.register(CreateTaskTool(mockRepo));

    orchestrator = AssistantOrchestrator(
      engine: mockEngine,
      contextEngine: mockContextEngine,
      toolRegistry: toolRegistry,
      composer: WorkspaceComposer(),
    );
  });

  test('Test A - Create Task (success loop)', () async {
    // GPT-4o decides to call the tool
    mockEngine.nextResponse = AiToolCallsResponse([
      AiToolCall(
        toolName: 'create_task',
        arguments: {'title': 'Call Ahmad', 'type': 'call', 'due_date': 'tomorrow'},
        callId: 'call_123',
      )
    ]);

    final response = await orchestrator.handle('user_123', AssistantInput(text: 'Remind me to call Ahmad tomorrow'));

    // Task must be created in the actual repository
    expect(mockRepo.tasks.length, 1);
    expect(mockRepo.tasks.first.title, 'Call Ahmad');
    expect(mockRepo.tasks.first.type, TaskType.call);
    expect(mockRepo.tasks.first.dueDate, isNotNull);

    // Response must contain structured tool success
    expect(response.toolResults.length, 1);
    expect(response.toolResults.first, isA<ToolSuccess>());
    
    // GPT-4o should be called a second time to generate a natural language confirmation
    expect(mockEngine.lastRequest!.toolResults, isNotEmpty);
    expect(response.message, 'Mock confirmation message');
  });

  test('Test C - Ambiguity (LLM asks for clarification)', () async {
    // GPT-4o decides no tool is needed yet, asks for more info
    mockEngine.nextResponse = AiTextResponse('Which Ahmad do you mean? Ahmad Zaki or Ahmad Faizal?');

    final response = await orchestrator.handle('user_123', AssistantInput(text: 'Call Ahmad'));

    // No tasks created
    expect(mockRepo.tasks.length, 0);
    expect(response.toolResults, isEmpty);
    expect(response.message, 'Which Ahmad do you mean? Ahmad Zaki or Ahmad Faizal?');
  });

  test('Test D - Tool Failure (repository throws)', () async {
    mockRepo.shouldFail = true;

    // GPT-4o attempts to create the task
    mockEngine.nextResponse = AiToolCallsResponse([
      AiToolCall(
        toolName: 'create_task',
        arguments: {'title': 'Call Ahmad'},
        callId: 'call_123',
      )
    ]);

    final response = await orchestrator.handle('user_123', AssistantInput(text: 'Remind me to call Ahmad'));

    // Task was NOT created
    expect(mockRepo.tasks.length, 0);
    
    // Orchestrator returns tool error
    expect(response.toolResults.length, 1);
    expect(response.toolResults.first, isA<ToolError>());
    
    // The error is fed back to GPT-4o so it knows it failed
    final feedback = mockEngine.lastRequest!.toolResults.last['content'] as String;
    expect(feedback, contains('"success":false'));
    expect(feedback, contains('Firestore failure'));
  });
}

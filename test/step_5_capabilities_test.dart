import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/core/assistant/tools/get_pipeline_tool.dart';
import 'package:mindspace/core/assistant/tools/get_schedule_tool.dart';
import 'package:mindspace/core/assistant/tools/get_waiting_on_tool.dart';
import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/assistant/tools/update_task_tool.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/repositories/task_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/core/assistant/context_engine.dart';
import 'package:mindspace/core/assistant/orchestrator.dart';
import 'package:mindspace/core/assistant/workspace.dart';
import 'package:mindspace/core/assistant/workspace_composer.dart';

class FakeFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class MockTaskRepository extends TaskRepository {
  MockTaskRepository() : super(firestore: FakeFirestore());
  
  final Map<String, Task> tasks = {};
  bool shouldFail = false;

  @override
  Future<List<Task>> getTasks(String userId, {TaskStatus? status, TaskPriority? priority, int limit = 50}) async {
    if (shouldFail) throw Exception('Repo failure');
    return tasks.values.toList();
  }

  @override
  Future<Task?> getTask(String userId, String taskId) async {
    return tasks[taskId];
  }

  @override
  Future<void> updateTask(String userId, Task task) async {
    if (shouldFail) throw Exception('Repo failure');
    tasks[task.id] = task;
  }
}

void main() {
  late MockTaskRepository repo;
  
  setUp(() {
    repo = MockTaskRepository();
  });

  test('Pipeline read tool retrieves work tasks', () async {
    final tool = GetPipelineTool(repo);
    
    repo.tasks['t1'] = Task(
      id: 't1', title: 'Quote 1', createdAt: DateTime.now(), 
      type: TaskType.work, workStage: WorkStage.voQuotation, clientName: 'Sunray'
    );
    repo.tasks['t2'] = Task(
      id: 't2', title: 'Buy milk', createdAt: DateTime.now(), 
      type: TaskType.personal
    );

    final res = await tool.execute('user1', {});
    expect(res, isA<ToolSuccess>());
    final success = res as ToolSuccess;
    expect(success.entityType, 'workspace_pipeline');
    
    final items = success.data?['items'] as List;
    expect(items.length, 1);
    expect(items.first['title'], 'Quote 1');
  });

  test('Waiting on tool retrieves blocked/waiting items', () async {
    final tool = GetWaitingOnTool(repo);
    
    repo.tasks['t1'] = Task(
      id: 't1', title: 'Ask Ahmad', createdAt: DateTime.now(), 
      status: TaskStatus.waiting
    );
    repo.tasks['t2'] = Task(
      id: 't2', title: 'Check invoice', createdAt: DateTime.now(), 
      waitingFor: 'Finance'
    );
    repo.tasks['t3'] = Task(
      id: 't3', title: 'Buy milk', createdAt: DateTime.now(), 
    );

    final res = await tool.execute('user1', {});
    final success = res as ToolSuccess;
    expect(success.entityType, 'workspace_waiting_on');
    
    final items = success.data?['items'] as List;
    expect(items.length, 2);
  });

  test('Schedule tool retrieves events for a date', () async {
    final tool = GetScheduleTool(repo);
    
    repo.tasks['t1'] = Task(
      id: 't1', title: 'Meeting', createdAt: DateTime.now(), 
      dueDate: DateTime(2026, 9, 13, 15, 0), type: TaskType.appointment
    );
    repo.tasks['t2'] = Task(
      id: 't2', title: 'Buy milk', createdAt: DateTime.now(), 
    );

    final res = await tool.execute('user1', {'date': '2026-09-13'});
    final success = res as ToolSuccess;
    expect(success.entityType, 'workspace_schedule');
    
    final items = success.data?['items'] as List;
    expect(items.length, 1);
    expect(items.first['title'], 'Meeting');
  });

  test('Pipeline write updates stage successfully', () async {
    final tool = UpdateTaskTool(repo);
    
    repo.tasks['t1'] = Task(
      id: 't1', title: 'Quote 1', createdAt: DateTime.now(), 
      type: TaskType.work, workStage: WorkStage.voQuotation
    );

    final res = await tool.execute('user1', {
      'task_id': 't1',
      'work_stage': 'approved'
    });
    
    expect(res, isA<ToolSuccess>());
    expect(repo.tasks['t1']!.workStage, WorkStage.approved);
  });

  test('Pipeline write failure propagates error', () async {
    final tool = UpdateTaskTool(repo);
    
    repo.tasks['t1'] = Task(
      id: 't1', title: 'Quote 1', createdAt: DateTime.now(), 
      type: TaskType.work, workStage: WorkStage.voQuotation
    );
    
    repo.shouldFail = true;

    final res = await tool.execute('user1', {
      'task_id': 't1',
      'work_stage': 'approved'
    });
    
    expect(res, isA<ToolError>());
    expect(repo.tasks['t1']!.workStage, WorkStage.voQuotation); // Remains unchanged
  });

  test('Cross-domain planning workspace composition', () {
    final composer = WorkspaceComposer();
    final context = AssistantContext(now: DateTime.now());
    
    final response = AssistantResponse(
      message: 'Here is your afternoon plan.',
      toolResults: [
        ToolSuccess(entityType: 'workspace_schedule', message: 'Success', data: {
          'items': [{'id': 't1', 'title': 'Meeting'}]
        }),
        ToolSuccess(entityType: 'workspace_pipeline', message: 'Success', data: {
          'items': [{'id': 't2', 'title': 'Quote'}]
        }),
        ToolError(errorCode: 'WAITING_ERROR', message: 'Failed to fetch waiting on'),
      ],
    );

    final workspace = composer.compose(response, context);

    expect(workspace, isNotNull);
    expect(workspace!.workspaceType, 'planning');
    expect(workspace.sections.length, 2); // Schedule and Pipeline
    
    expect(workspace.sections[0].id, 'planning_schedule');
    expect((workspace.sections[0].components.first as TaskRefComponent).taskId, 't1');

    expect(workspace.sections[1].id, 'planning_pipeline');
    expect((workspace.sections[1].components.first as TaskRefComponent).taskId, 't2');
  });
}

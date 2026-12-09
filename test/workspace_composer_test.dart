import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/core/assistant/context_engine.dart';
import 'package:mindspace/core/assistant/intent.dart';
import 'package:mindspace/core/assistant/orchestrator.dart';
import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/assistant/workspace.dart';
import 'package:mindspace/core/assistant/workspace_composer.dart';
import 'package:mindspace/core/models/task_model.dart';

void main() {
  late WorkspaceComposer composer;

  setUp(() {
    composer = WorkspaceComposer();
  });

  test('Daily Overview - Empty State', () {
    final context = AssistantContext(
      now: DateTime(2026, 9, 13, 19, 0),
    ); // Empty lists by default

    final response = AssistantResponse(
      message: 'Here is your overview',
      toolResults: [const ToolSuccess(entityType: 'workspace_daily', message: 'Success')],
    );

    final workspace = composer.compose(response, context);

    expect(workspace, isNotNull);
    expect(workspace!.workspaceType, 'daily_overview');
    expect(workspace.sections.length, 1);
    
    final emptySection = workspace.sections.first;
    expect(emptySection.id, 'today_empty');
    expect(emptySection.components.first, isA<TextComponent>());
    expect((emptySection.components.first as TextComponent).text, contains('no tasks'));
  });

  test('Daily Overview - Populated State (Overdue + Today)', () {
    final overdueTask = Task(
      id: 't1',
      title: 'Overdue Task',
      status: TaskStatus.todo,
      dueDate: DateTime(2026, 9, 12),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      type: TaskType.task,
    );

    final todayTask = Task(
      id: 't2',
      title: 'Today Task',
      status: TaskStatus.todo,
      dueDate: DateTime(2026, 9, 13, 19, 0),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      type: TaskType.task,
    );

    final context = AssistantContext(
      now: DateTime(2026, 9, 13, 19, 0),
      overdueTasks: [overdueTask],
      todayTasks: [todayTask],
    );

    final response = AssistantResponse(
      message: 'Here is your overview',
      toolResults: [const ToolSuccess(entityType: 'workspace_daily', message: 'Success')],
    );

    final workspace = composer.compose(response, context);

    expect(workspace, isNotNull);
    expect(workspace!.sections.length, 2);

    final overdueSection = workspace.sections[0];
    expect(overdueSection.title, 'OVERDUE');
    expect(overdueSection.components.first, isA<ChecklistComponent>());
    
    final checklist = overdueSection.components.first as ChecklistComponent;
    expect(checklist.items.first.taskId, 't1');
    expect(checklist.items.first.label, 'Overdue Task');

    final todaySection = workspace.sections[1];
    expect(todaySection.title, 'TODAY');
    expect((todaySection.components.first as ChecklistComponent).items.first.taskId, 't2');
  });

  test('Task List Workspace - From Search Results', () {
    final context = AssistantContext(now: DateTime.now());
    
    final response = AssistantResponse(
      message: 'Found these tasks',
      toolResults: [
        ToolSuccess(
          entityType: 'task_list',
          message: 'Found 1 task',
          data: {
            'tasks': [
              {'id': 't1', 'title': 'High Priority Task', 'status': 'todo'}
            ]
          }
        )
      ],
    );

    final workspace = composer.compose(response, context);

    expect(workspace, isNotNull);
    expect(workspace!.workspaceType, 'task_list');
    expect(workspace.sections.length, 1);
    
    final section = workspace.sections.first;
    expect(section.components.first, isA<TaskCollectionComponent>());
    final collection = section.components.first as TaskCollectionComponent;
    expect(collection.taskIds.length, 1);
    expect(collection.taskIds.first, 't1');
  });
}

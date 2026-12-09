import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/assistant/workspace.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/lists/providers/list_provider.dart';
import 'package:mindspace/features/auth/auth_provider.dart';

/// Defines an actionable event from a Workspace component.
abstract class WorkspaceActionPayload {
  const WorkspaceActionPayload();
}

// Task Actions
class CompleteTaskAction extends WorkspaceActionPayload {
  final String taskId;
  final bool isCompleted;
  const CompleteTaskAction(this.taskId, {this.isCompleted = true});
}

class DeferTaskAction extends WorkspaceActionPayload {
  final String taskId;
  final DateTime to;
  const DeferTaskAction(this.taskId, this.to);
}

class DeleteTaskAction extends WorkspaceActionPayload {
  final String taskId;
  const DeleteTaskAction(this.taskId);
}

class MovePipelineStageAction extends WorkspaceActionPayload {
  final String taskId;
  final String stage;
  const MovePipelineStageAction(this.taskId, this.stage);
}

// List Actions
class ToggleListItemAction extends WorkspaceActionPayload {
  final String listId;
  final String itemId;
  final bool isCompleted;
  const ToggleListItemAction(this.listId, this.itemId, this.isCompleted);
}

class AddListItemAction extends WorkspaceActionPayload {
  final String listId;
  final String text;
  const AddListItemAction(this.listId, this.text);
}

class EditListItemAction extends WorkspaceActionPayload {
  final String listId;
  final String itemId;
  final String text;
  const EditListItemAction(this.listId, this.itemId, this.text);
}

class RemoveListItemAction extends WorkspaceActionPayload {
  final String listId;
  final String itemId;
  const RemoveListItemAction(this.listId, this.itemId);
}

/// Dispatches [WorkspaceActionPayload]s to the appropriate domain repository.
class ActionDispatcher {
  final Ref _ref;

  ActionDispatcher(this._ref);

  Future<void> dispatch(WorkspaceActionPayload action) async {
    final userId = _ref.read(currentUserIdProvider);
    if (userId == null) return;

    final taskRepo = _ref.read(taskRepositoryProvider);
    final listRepo = _ref.read(listRepositoryProvider);

    if (action is CompleteTaskAction) {
      if (action.isCompleted) {
        await taskRepo.completeTask(userId, action.taskId);
      }
      _ref.invalidate(taskByIdProvider(action.taskId));
      _ref.invalidate(taskListProvider);
    } 
    else if (action is DeferTaskAction) {
      await taskRepo.deferTask(userId, action.taskId, to: action.to);
      _ref.invalidate(taskByIdProvider(action.taskId));
      _ref.invalidate(taskListProvider);
    }
    else if (action is DeleteTaskAction) {
      await taskRepo.deleteTask(userId, action.taskId);
      _ref.invalidate(taskByIdProvider(action.taskId));
      _ref.invalidate(taskListProvider);
    }
    
    // List operations
    else if (action is ToggleListItemAction) {
      await listRepo.toggleItem(userId, action.listId, action.itemId, action.isCompleted);
      _ref.invalidate(listProvider(action.listId));
    }
    else if (action is AddListItemAction) {
      await listRepo.addListItem(userId, action.listId, action.text);
      _ref.invalidate(listProvider(action.listId));
    }
    else if (action is EditListItemAction) {
      await listRepo.editListItem(userId, action.listId, action.itemId, action.text);
      _ref.invalidate(listProvider(action.listId));
    }
    else if (action is RemoveListItemAction) {
      await listRepo.removeListItem(userId, action.listId, action.itemId);
      _ref.invalidate(listProvider(action.listId));
    }
  }
}

final actionDispatcherProvider = Provider<ActionDispatcher>((ref) {
  return ActionDispatcher(ref);
});

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/core/models/task_model.dart';

class TaskRepository {
  final FirebaseFirestore _firestore;

  TaskRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _tasksCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('tasks');

  Future<List<Task>> getTasks(String userId, {TaskStatus? status, TaskPriority? priority, int limit = 50}) async {
    Query<Map<String, dynamic>> query = _tasksCollection(userId);
    if (status != null) query = query.where('status', isEqualTo: status.toFirestoreString());
    if (priority != null) query = query.where('priority', isEqualTo: priority.toFirestoreString());
    query = query.orderBy('created_at', descending: true);
    if (limit > 0) query = query.limit(limit);
    final snapshot = await query.get();
    return snapshot.docs.map((doc) => Task.fromDocument(doc)).toList();
  }

  Future<Task?> getTask(String userId, String taskId) async {
    final doc = await _tasksCollection(userId).doc(taskId).get();
    if (!doc.exists) return null;
    return Task.fromDocument(doc);
  }

  Future<String> createTask(String userId, Task task) async {
    final docRef = await _tasksCollection(userId).add(task.toFirestore());
    return docRef.id;
  }

  Future<void> updateTask(String userId, Task task) async {
    final data = task.toFirestore();
    final keysToClear = <String>[
      if (task.description == null) 'description',
      if (task.projectId == null) 'project_id',
      if (task.contactId == null) 'contact_id',
      if (task.dueDate == null) 'due_date',
      if (task.reminderDate == null) 'reminder_date',
      if (task.estimatedMinutes == null) 'estimated_minutes',
      if (task.waitingFor == null) 'waiting_for',
      if (task.parentTaskId == null) 'parent_task_id',
      if (task.clientName == null) 'client_name',
      if (task.amount == null) 'amount',
      if (task.quoteStatus == QuoteStatus.none) 'quote_status',
      if (task.repeat == RepeatRule.none) 'repeat',
      if (task.status != TaskStatus.completed) 'completed_at',
      if (task.scheduledDate == null) 'scheduled_date',
      if (task.startTime == null) 'start_time',
      if (task.manualQuadrant == null) 'manual_quadrant',
      if (task.manualQuadrant == null) 'eisenhower_quadrant',
    ];
    final payload = <String, dynamic>{
      for (final k in keysToClear) k: FieldValue.delete(),
      ...data,
    };
    await _tasksCollection(userId).doc(task.id).update(payload);
  }

  Future<void> deleteTask(String userId, String taskId) async {
    await _tasksCollection(userId).doc(taskId).delete();
  }

  /// Completes a task. If the task has a repeat rule, a new "next instance"
  /// is created with its due date rolled forward; its id is returned.
  /// Returns null for non-repeating tasks.
  Future<String?> completeTask(String userId, String taskId) async {
    final doc = _tasksCollection(userId).doc(taskId);
    final snap = await doc.get();
    final task = snap.exists ? Task.fromDocument(snap) : null;

    await doc.update({
      'status': 'completed',
      'completed_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });

    if (task == null || task.repeat == RepeatRule.none) return null;
    return _rollForward(userId, task);
  }

  /// Creates the next occurrence of a repeating task, anchored to the
  /// original task's due date (keeps the cadence stable).
  Future<String?> _rollForward(String userId, Task task) async {
    final baseDue = task.dueDate ?? DateTime.now();
    final next = nextOccurrence(baseDue, task.repeat);
    final newId = await createTask(userId, Task(
      id: '',
      title: task.title,
      description: task.description,
      status: TaskStatus.todo,
      priority: task.priority,
      type: task.type,
      projectId: task.projectId,
      contactId: task.contactId,
      dueDate: next,
      reminderDate: task.reminderDate != null
          ? DateTime(next.year, next.month, next.day,
              task.reminderDate!.hour, task.reminderDate!.minute)
          : null,
      estimatedMinutes: task.estimatedMinutes,
      waitingFor: task.waitingFor,
      parentTaskId: task.parentTaskId ?? task.id,
      source: 'repeat',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      aiGenerated: task.aiGenerated,
      tags: task.tags,
      deferredCount: 0,
      quoteStatus: QuoteStatus.none,
      clientName: task.clientName,
      amount: task.amount,
      repeat: task.repeat,
    ));
    return newId;
  }

  /// Computes the next occurrence of [from] for a repeat rule.
  static DateTime nextOccurrence(DateTime from, RepeatRule repeat) {
    switch (repeat) {
      case RepeatRule.none:
        return from;
      case RepeatRule.daily:
        return from.add(const Duration(days: 1));
      case RepeatRule.weekly:
        return from.add(const Duration(days: 7));
      case RepeatRule.monthly:
        final year = from.month == 12 ? from.year + 1 : from.year;
        final month = from.month == 12 ? 1 : from.month + 1;
        final lastDay = DateTime(year, month + 1, 0).day;
        final day = from.day > lastDay ? lastDay : from.day;
        return DateTime(year, month, day, from.hour, from.minute, from.second);
    }
  }

  /// Snooze a task: push its due date one day later and return it to todo.
  Future<void> deferTask(String userId, String taskId, {DateTime? to}) async {
    final target = to ?? DateTime.now().add(const Duration(days: 1));
    await _tasksCollection(userId).doc(taskId).update({
      'due_date': Timestamp.fromDate(target),
      'status': 'todo',
      'deferred_count': FieldValue.increment(1),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /// Update a task's quote lifecycle status.
  Future<void> updateQuoteStatus(String userId, String taskId, QuoteStatus status) async {
    await _tasksCollection(userId).doc(taskId).update({
      'quote_status': status.toFirestoreString(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<List<Task>> getTasksDueToday(String userId) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final snapshot = await _tasksCollection(userId)
        .where('due_date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('due_date', isLessThan: Timestamp.fromDate(endOfDay))
        .get();
    return snapshot.docs.map((doc) => Task.fromDocument(doc)).toList();
  }
}

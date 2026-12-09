import 'package:cloud_firestore/cloud_firestore.dart';

enum TaskStatus { inbox, todo, inProgress, waiting, completed, cancelled }
enum TaskPriority { low, medium, high, urgent }
enum TaskType { task, followUp, call, message, purchase, payment, appointment, personal, work }
enum QuoteStatus { none, draft, sent, followUp, won, lost }
enum RepeatRule { none, daily, weekly, monthly }
enum EisenhowerQuadrant { doFirst, schedule, delegate, eliminate }

extension EisenhowerQuadrantExtension on EisenhowerQuadrant {
  String toFirestoreString() => name;

  static EisenhowerQuadrant? fromFirestoreString(String? str) {
    if (str == null) return null;
    return EisenhowerQuadrant.values.firstWhere(
      (e) => e.name == str,
      orElse: () => EisenhowerQuadrant.doFirst,
    );
  }
}

extension RepeatRuleExtension on RepeatRule {
  String toFirestoreString() => name;

  static RepeatRule fromFirestoreString(String str) {
    return RepeatRule.values.firstWhere(
      (e) => e.name == str,
      orElse: () => RepeatRule.none,
    );
  }
}

extension TaskStatusExtension on TaskStatus {
  String toFirestoreString() {
    switch (this) {
      case TaskStatus.inbox: return 'inbox';
      case TaskStatus.todo: return 'todo';
      case TaskStatus.inProgress: return 'in_progress';
      case TaskStatus.waiting: return 'waiting';
      case TaskStatus.completed: return 'completed';
      case TaskStatus.cancelled: return 'cancelled';
    }
  }

  static TaskStatus fromFirestoreString(String str) {
    switch (str) {
      case 'inbox': return TaskStatus.inbox;
      case 'todo': return TaskStatus.todo;
      case 'in_progress': return TaskStatus.inProgress;
      case 'waiting': return TaskStatus.waiting;
      case 'completed': return TaskStatus.completed;
      case 'cancelled': return TaskStatus.cancelled;
      default: return TaskStatus.inbox;
    }
  }
}

extension TaskPriorityExtension on TaskPriority {
  String toFirestoreString() {
    return name;
  }
  static TaskPriority fromFirestoreString(String str) {
    return TaskPriority.values.firstWhere(
      (e) => e.name == str, 
      orElse: () => TaskPriority.medium
    );
  }
}

extension TaskTypeExtension on TaskType {
  String toFirestoreString() {
    switch (this) {
      case TaskType.task: return 'task';
      case TaskType.followUp: return 'follow_up';
      case TaskType.call: return 'call';
      case TaskType.message: return 'message';
      case TaskType.purchase: return 'purchase';
      case TaskType.payment: return 'payment';
      case TaskType.appointment: return 'appointment';
      case TaskType.personal: return 'personal';
      case TaskType.work: return 'work';
    }
  }
  
  static TaskType fromFirestoreString(String str) {
    switch (str) {
      case 'task': return TaskType.task;
      case 'follow_up': return TaskType.followUp;
      case 'call': return TaskType.call;
      case 'message': return TaskType.message;
      case 'purchase': return TaskType.purchase;
      case 'payment': return TaskType.payment;
      case 'appointment': return TaskType.appointment;
      case 'personal': return TaskType.personal;
      case 'work': return TaskType.work;
      default: return TaskType.task;
    }
  }
}

extension QuoteStatusExtension on QuoteStatus {
  String toFirestoreString() {
    switch (this) {
      case QuoteStatus.none: return 'none';
      case QuoteStatus.draft: return 'draft';
      case QuoteStatus.sent: return 'sent';
      case QuoteStatus.followUp: return 'follow_up';
      case QuoteStatus.won: return 'won';
      case QuoteStatus.lost: return 'lost';
    }
  }

  static QuoteStatus fromFirestoreString(String str) {
    switch (str) {
      case 'draft': return QuoteStatus.draft;
      case 'sent': return QuoteStatus.sent;
      case 'follow_up': return QuoteStatus.followUp;
      case 'won': return QuoteStatus.won;
      case 'lost': return QuoteStatus.lost;
      default: return QuoteStatus.none;
    }
  }
}

enum WorkStage { none, claim, voQuotation, pendingSignOff, approved }

extension WorkStageExtension on WorkStage {
  String toFirestoreString() {
    switch (this) {
      case WorkStage.none: return 'none';
      case WorkStage.claim: return 'claim';
      case WorkStage.voQuotation: return 'vo_quotation';
      case WorkStage.pendingSignOff: return 'pending_sign_off';
      case WorkStage.approved: return 'approved';
    }
  }

  static WorkStage fromFirestoreString(String str) {
    switch (str) {
      case 'claim': return WorkStage.claim;
      case 'vo_quotation': return WorkStage.voQuotation;
      case 'pending_sign_off': return WorkStage.pendingSignOff;
      case 'approved': return WorkStage.approved;
      default: return WorkStage.none;
    }
  }
}

class Task {
  final String id;
  final String title;
  final String? description;
  final TaskStatus status;
  final TaskPriority priority;
  final TaskType type;
  final String? projectId;
  final String? contactId;
  final DateTime? dueDate;
  final DateTime? reminderDate;
  final int? estimatedMinutes;
  final int elapsedMinutes;
  final String? waitingFor;
  final String? parentTaskId;
  final String? source; // 'manual', 'capture', 'ai'
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;
  final bool aiGenerated;
  final List<String> tags;
  final int deferredCount;
  final QuoteStatus quoteStatus;
  final String? clientName;
  final double? amount;
  final RepeatRule repeat;
  final WorkStage workStage;
  final DateTime? scheduledDate;
  final DateTime? startTime;
  final EisenhowerQuadrant? manualQuadrant;
  final String? trackerId;
  final String? entryId;

  const Task({
    required this.id,
    required this.title,
    this.description,
    this.status = TaskStatus.todo,
    this.priority = TaskPriority.medium,
    this.type = TaskType.task,
    this.projectId,
    this.contactId,
    this.dueDate,
    this.scheduledDate,
    this.startTime,
    this.reminderDate,
    this.estimatedMinutes,
    this.elapsedMinutes = 0,
    this.waitingFor,
    this.parentTaskId,
    this.source,
    required this.createdAt,
    this.updatedAt,
    this.completedAt,
    this.aiGenerated = false,
    this.tags = const [],
    this.deferredCount = 0,
    this.quoteStatus = QuoteStatus.none,
    this.clientName,
    this.amount,
    this.repeat = RepeatRule.none,
    this.workStage = WorkStage.none,
    this.manualQuadrant,
    this.trackerId,
    this.entryId,
  });

  EisenhowerQuadrant? get effectiveQuadrant {
    if (manualQuadrant != null) return manualQuadrant;
    
    // Only derive if we have strong signals
    final bool isImportant = (priority == TaskPriority.high || priority == TaskPriority.urgent);
    final bool isUrgent = priority == TaskPriority.urgent || 
                          (dueDate != null && !dueDate!.isAfter(DateTime.now().add(const Duration(days: 2))));

    // If it's a default task (medium priority, no due date), leave it uncategorized
    if (!isImportant && !isUrgent && priority == TaskPriority.medium && dueDate == null) return null;

    if (isUrgent && isImportant) return EisenhowerQuadrant.doFirst;
    if (!isUrgent && isImportant) return EisenhowerQuadrant.schedule;
    if (isUrgent && !isImportant) return EisenhowerQuadrant.delegate;
    return EisenhowerQuadrant.eliminate;
  }

  Task copyWith({
    String? id,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    TaskType? type,
    String? projectId,
    String? contactId,
    DateTime? dueDate,
    DateTime? scheduledDate,
    DateTime? startTime,
    DateTime? reminderDate,
    int? estimatedMinutes,
    int? elapsedMinutes,
    String? waitingFor,
    String? parentTaskId,
    String? source,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
    bool? aiGenerated,
    List<String>? tags,
    int? deferredCount,
    QuoteStatus? quoteStatus,
    String? clientName,
    double? amount,
    RepeatRule? repeat,
    WorkStage? workStage,
    EisenhowerQuadrant? manualQuadrant,
    bool clearManualQuadrant = false,
    String? trackerId,
    String? entryId,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      type: type ?? this.type,
      projectId: projectId ?? this.projectId,
      contactId: contactId ?? this.contactId,
      dueDate: dueDate ?? this.dueDate,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      startTime: startTime ?? this.startTime,
      reminderDate: reminderDate ?? this.reminderDate,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      elapsedMinutes: elapsedMinutes ?? this.elapsedMinutes,
      waitingFor: waitingFor ?? this.waitingFor,
      parentTaskId: parentTaskId ?? this.parentTaskId,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
      aiGenerated: aiGenerated ?? this.aiGenerated,
      tags: tags ?? this.tags,
      deferredCount: deferredCount ?? this.deferredCount,
      quoteStatus: quoteStatus ?? this.quoteStatus,
      clientName: clientName ?? this.clientName,
      amount: amount ?? this.amount,
      repeat: repeat ?? this.repeat,
      workStage: workStage ?? this.workStage,
      manualQuadrant: clearManualQuadrant ? null : (manualQuadrant ?? this.manualQuadrant),
      trackerId: trackerId ?? this.trackerId,
      entryId: entryId ?? this.entryId,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      if (description != null) 'description': description,
      'status': status.toFirestoreString(),
      'priority': priority.toFirestoreString(),
      'type': type.toFirestoreString(),
      if (projectId != null) 'project_id': projectId,
      if (contactId != null) 'contact_id': contactId,
      if (dueDate != null) 'due_date': Timestamp.fromDate(dueDate!),
      if (scheduledDate != null) 'scheduled_date': Timestamp.fromDate(scheduledDate!),
      if (startTime != null) 'start_time': Timestamp.fromDate(startTime!),
      if (reminderDate != null) 'reminder_date': Timestamp.fromDate(reminderDate!),
      if (estimatedMinutes != null) 'estimated_minutes': estimatedMinutes,
      'elapsed_minutes': elapsedMinutes,
      if (waitingFor != null) 'waiting_for': waitingFor,
      if (parentTaskId != null) 'parent_task_id': parentTaskId,
      if (source != null) 'source': source,
      'created_at': Timestamp.fromDate(createdAt),
      if (updatedAt != null) 'updated_at': Timestamp.fromDate(updatedAt!),
      if (completedAt != null) 'completed_at': Timestamp.fromDate(completedAt!),
      'ai_generated': aiGenerated,
      'tags': tags,
      if (deferredCount > 0) 'deferred_count': deferredCount,
      if (quoteStatus != QuoteStatus.none) 'quote_status': quoteStatus.toFirestoreString(),
      if (clientName != null && clientName!.isNotEmpty) 'client_name': clientName,
      if (amount != null) 'amount': amount,
      if (repeat != RepeatRule.none) 'repeat': repeat.toFirestoreString(),
      if (workStage != WorkStage.none) 'work_stage': workStage.toFirestoreString(),
      if (manualQuadrant != null) 'manual_quadrant': manualQuadrant!.toFirestoreString(),
      // Keep old key for a while so older apps don't break
      if (manualQuadrant != null) 'eisenhower_quadrant': manualQuadrant!.toFirestoreString(),
      if (trackerId != null) 'tracker_id': trackerId,
      if (entryId != null) 'entry_id': entryId,
    };
  }

  factory Task.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Task(
      id: documentId,
      title: data['title'] as String? ?? '',
      description: data['description'] as String?,
      status: data['status'] != null 
          ? TaskStatusExtension.fromFirestoreString(data['status'] as String) 
          : TaskStatus.inbox,
      priority: data['priority'] != null 
          ? TaskPriorityExtension.fromFirestoreString(data['priority'] as String) 
          : TaskPriority.medium,
      type: data['type'] != null 
          ? TaskTypeExtension.fromFirestoreString(data['type'] as String) 
          : TaskType.task,
      projectId: data['project_id'] as String?,
      contactId: data['contact_id'] as String?,
      dueDate: (data['due_date'] as Timestamp?)?.toDate(),
      scheduledDate: (data['scheduled_date'] as Timestamp?)?.toDate(),
      startTime: (data['start_time'] as Timestamp?)?.toDate(),
      reminderDate: (data['reminder_date'] as Timestamp?)?.toDate(),
      estimatedMinutes: data['estimated_minutes'] as int?,
      elapsedMinutes: data['elapsed_minutes'] as int? ?? 0,
      waitingFor: data['waiting_for'] as String?,
      parentTaskId: data['parent_task_id'] as String?,
      source: data['source'] as String?,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate(),
      completedAt: (data['completed_at'] as Timestamp?)?.toDate(),
      aiGenerated: data['ai_generated'] as bool? ?? false,
      tags: List<String>.from(data['tags'] ?? []),
      deferredCount: data['deferred_count'] as int? ?? 0,
      quoteStatus: data['quote_status'] != null
          ? QuoteStatusExtension.fromFirestoreString(data['quote_status'] as String)
          : QuoteStatus.none,
      clientName: data['client_name'] as String?,
      amount: (data['amount'] as num?)?.toDouble(),
      repeat: data['repeat'] != null
          ? RepeatRuleExtension.fromFirestoreString(data['repeat'] as String)
          : RepeatRule.none,
      workStage: data['work_stage'] != null
          ? WorkStageExtension.fromFirestoreString(data['work_stage'] as String)
          : WorkStage.none,
      manualQuadrant: data['manual_quadrant'] != null
          ? EisenhowerQuadrantExtension.fromFirestoreString(data['manual_quadrant'] as String)
          : data['eisenhower_quadrant'] != null
              ? EisenhowerQuadrantExtension.fromFirestoreString(data['eisenhower_quadrant'] as String)
              : null,
      trackerId: data['tracker_id'] as String?,
      entryId: data['entry_id'] as String?,
    );
  }

  factory Task.fromDocument(DocumentSnapshot doc) {
    return Task.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }
}

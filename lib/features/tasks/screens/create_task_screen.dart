import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/models/project_model.dart';
import 'package:mindspace/core/services/notification_service.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/projects/providers/project_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';

class CreateTaskScreen extends ConsumerStatefulWidget {
  final Task? task;
  final String? initialProjectId;
  final String? initialProjectName;

  const CreateTaskScreen({
    super.key, 
    this.task,
    this.initialProjectId,
    this.initialProjectName,
  });

  bool get isEditing => task != null;

  @override
  ConsumerState<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends ConsumerState<CreateTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _clientController = TextEditingController();
  final _amountController = TextEditingController();

  TaskPriority _priority = TaskPriority.medium;
  TaskStatus _status = TaskStatus.inbox;
  QuoteStatus _quoteStatus = QuoteStatus.none;
  RepeatRule _repeat = RepeatRule.none;
  DateTime? _dueDate;
  DateTime? _scheduledDate;
  DateTime? _startTime;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 9, minute: 0);
  bool _remindMe = true;
  String? _projectId;
  String? _projectName;

  static const String _newProjectOption = '__new__';
  static const String _noProjectOption = '';

  @override
  void initState() {
    super.initState();
    if (widget.task != null) {
      final t = widget.task!;
      _titleController.text = t.title;
      _descController.text = t.description ?? '';
      _clientController.text = t.clientName ?? '';
      _amountController.text = t.amount?.toString() ?? '';
      _priority = t.priority;
      _status = t.status;
      _repeat = t.repeat;
      _quoteStatus = t.quoteStatus;
      _dueDate = t.dueDate;
      _scheduledDate = t.scheduledDate;
      _startTime = t.startTime;
      if (t.reminderDate != null) {
        _remindMe = true;
        _reminderTime = TimeOfDay.fromDateTime(t.reminderDate!);
      }
      _projectId = t.projectId ?? widget.initialProjectId;
      _projectName = t.tags.isNotEmpty ? t.tags.first : widget.initialProjectName;
    } else {
      _projectId = widget.initialProjectId;
      _projectName = widget.initialProjectName;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _clientController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF9D4EDD),
              onPrimary: Colors.white,
              surface: Color(0xFF12121A),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _dueDate) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  Future<String?> _promptNewProject(BuildContext context) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF12121A),
        title: const Text('New Project', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Project name',
            hintStyle: TextStyle(color: Colors.white38),
            filled: true,
            fillColor: Color(0xFF0A0A0F),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text(
              'Create',
              style: TextStyle(color: Color(0xFF9D4EDD), fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _saveTask() async {
    if (_formKey.currentState!.validate()) {
      final userId = ref.read(currentUserIdProvider);
      if (userId == null) return;

      final amount = double.tryParse(_amountController.text);
      final reminderDate = _remindMe && _dueDate != null
          ? DateTime(
              _dueDate!.year,
              _dueDate!.month,
              _dueDate!.day,
              _reminderTime.hour,
              _reminderTime.minute,
            )
          : null;

      final task = Task(
        id: '',
        title: _titleController.text,
        description: _descController.text.isEmpty ? null : _descController.text,
        status: _status,
        priority: _priority,
        repeat: _repeat,
        projectId: _projectId,
        tags: _projectName == null ? const <String>[] : <String>[_projectName!],
        dueDate: _dueDate,
        scheduledDate: _scheduledDate,
        startTime: _startTime,
        reminderDate: reminderDate,
        quoteStatus: _quoteStatus,
        clientName: _clientController.text.isEmpty ? null : _clientController.text.trim(),
        amount: amount,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final repo = ref.read(taskRepositoryProvider);

      final isEditing = widget.task != null;
      String taskId;
      if (isEditing) {
        taskId = widget.task!.id;
        await repo.updateTask(userId, task.copyWith(
          id: taskId,
          updatedAt: DateTime.now(),
        ));
      } else {
        taskId = await repo.createTask(userId, task);
      }

      if (isEditing) {
        // Cancel any previously scheduled reminders for this task.
        if (widget.task!.reminderDate != null) {
          await NotificationService.instance
              .cancel(widget.task!.reminderDate!.millisecondsSinceEpoch ~/ 1000);
        }
        await NotificationService.instance
            .cancel(NotificationService.taskNotificationId(taskId));
      }

      if (reminderDate != null && reminderDate.isAfter(DateTime.now())) {
        final title = task.title.length > 60 ? task.title.substring(0, 60) : task.title;
        if (_repeat != RepeatRule.none) {
          NotificationService.instance.scheduleRepeatingTaskReminder(
            taskId: taskId,
            title: title,
            at: reminderDate,
            components: switch (_repeat) {
              RepeatRule.daily => DateTimeComponents.time,
              RepeatRule.weekly => DateTimeComponents.dayOfWeekAndTime,
              RepeatRule.monthly => DateTimeComponents.dayOfMonthAndTime,
              RepeatRule.none => DateTimeComponents.time,
            },
          );
        } else {
          NotificationService.instance.scheduleTaskReminder(
            id: reminderDate.millisecondsSinceEpoch ~/ 1000,
            title: title,
            at: reminderDate,
            payload: 'task:$taskId',
          );
        }
      }

      ref.invalidate(taskListProvider);
      ref.invalidate(todayTasksProvider);
      if (isEditing) {
        ref.invalidate(taskByIdProvider(taskId));
      }
      
      if (mounted) {
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const inputDecoration = InputDecoration(
      filled: true,
      fillColor: Color(0xFF12121A), // surfaceContainerLow basically
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        borderSide: BorderSide.none,
      ),
      hintStyle: TextStyle(color: Colors.white54),
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Task' : 'New Task'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                style: const TextStyle(color: Colors.white),
                decoration: inputDecoration.copyWith(
                  hintText: 'Task title',
                ),
                validator: (value) => 
                    value == null || value.isEmpty ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descController,
                style: const TextStyle(color: Colors.white),
                maxLines: 3,
                decoration: inputDecoration.copyWith(
                  hintText: 'Description (optional)',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<TaskPriority>(
                      initialValue: _priority,
                      dropdownColor: const Color(0xFF12121A),
                      style: const TextStyle(color: Colors.white),
                      decoration: inputDecoration.copyWith(labelText: 'Priority'),
                      items: TaskPriority.values.map((priority) {
                        return DropdownMenuItem(
                          value: priority,
                          child: Text(priority.name.toUpperCase()),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _priority = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<TaskStatus>(
                      initialValue: _status,
                      dropdownColor: const Color(0xFF12121A),
                      style: const TextStyle(color: Colors.white),
                      decoration: inputDecoration.copyWith(labelText: 'Type'),
                      items: TaskStatus.values.map((status) {
                        return DropdownMenuItem(
                          value: status,
                          child: Text(status.name.toUpperCase()),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _status = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () => _selectDate(context),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF12121A),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, color: Colors.white70),
                      const SizedBox(width: 16),
                      Text(
                        _dueDate == null
                            ? 'No due date'
                            : '${_dueDate!.year}-${_dueDate!.month.toString().padLeft(2, '0')}-${_dueDate!.day.toString().padLeft(2, '0')}',
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                      ),
                      const Spacer(),
                      if (_dueDate != null)
                        Text(
                          _remindMe ? _reminderTime.format(context) : 'no reminder',
                          style: TextStyle(
                            color: _remindMe ? const Color(0xFF9D4EDD) : Colors.white38,
                            fontSize: 14,
                          ),
                        ),
                      Icon(
                        _remindMe ? Icons.notifications_active : Icons.notifications_off,
                        color: _remindMe ? const Color(0xFF9D4EDD) : Colors.white38,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
              if (_dueDate != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _reminderTime,
                          );
                          if (picked != null) {
                            setState(() => _reminderTime = picked);
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF12121A),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time, color: Colors.white54, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Remind at ${_reminderTime.format(context)}',
                                style: const TextStyle(color: Colors.white70, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Switch(
                      value: _remindMe,
                      activeTrackColor: const Color(0xFF9D4EDD),
                      onChanged: (v) => setState(() => _remindMe = v),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              // Scheduled Date Picker
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _scheduledDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) {
                    setState(() => _scheduledDate = picked);
                  }
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF12121A),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.schedule, color: Colors.white54, size: 20),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Scheduled Date (for Planner)', style: TextStyle(color: Colors.white54, fontSize: 12)),
                          Text(
                            _scheduledDate == null
                                ? 'Not scheduled'
                                : '${_scheduledDate!.year}-${_scheduledDate!.month.toString().padLeft(2, '0')}-${_scheduledDate!.day.toString().padLeft(2, '0')}',
                            style: const TextStyle(color: Colors.white, fontSize: 16),
                          ),
                        ],
                      ),
                      const Spacer(),
                      if (_scheduledDate != null)
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white38, size: 20),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => setState(() {
                            _scheduledDate = null;
                            _startTime = null;
                          }),
                        ),
                    ],
                  ),
                ),
              ),
              if (_scheduledDate != null) ...[
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: _startTime != null
                          ? TimeOfDay.fromDateTime(_startTime!)
                          : const TimeOfDay(hour: 9, minute: 0),
                    );
                    if (picked != null) {
                      setState(() {
                        final sd = _scheduledDate!;
                        _startTime = DateTime(sd.year, sd.month, sd.day, picked.hour, picked.minute);
                      });
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF12121A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time, color: Colors.white54, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          _startTime == null
                              ? 'Set Start Time'
                              : 'Starts at ${TimeOfDay.fromDateTime(_startTime!).format(context)}',
                          style: const TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              DropdownButtonFormField<RepeatRule>(
                initialValue: _repeat,
                dropdownColor: const Color(0xFF12121A),
                style: const TextStyle(color: Colors.white),
                decoration: inputDecoration.copyWith(labelText: 'Repeat'),
                items: RepeatRule.values.map((rule) {
                  return DropdownMenuItem(
                    value: rule,
                    child: Text(_repeatLabel(rule)),
                  );
                }).toList(),
                onChanged: _dueDate == null
                    ? null
                    : (val) {
                        if (val != null) setState(() => _repeat = val);
                      },
              ),
              if (_dueDate != null && _repeat != RepeatRule.none)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Auto-creates the next occurrence when you complete it.',
                    style: TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 16),
              _buildQuoteSection(context),
              const SizedBox(height: 16),
              _buildProjectField(context),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saveTask,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9D4EDD),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  widget.isEditing ? 'Save Changes' : 'Create Task',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuoteSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.request_quote_outlined, color: Color(0xFF9D4EDD), size: 20),
              SizedBox(width: 8),
              Text(
                'Quote details',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _clientController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              filled: true,
              fillColor: Color(0xFF0A0A0F),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
                borderSide: BorderSide.none,
              ),
              prefixIcon: Icon(Icons.person_outline, color: Colors.white38, size: 20),
              labelText: 'Client (optional)',
              labelStyle: TextStyle(color: Colors.white54),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<QuoteStatus>(
                  initialValue: _quoteStatus,
                  dropdownColor: const Color(0xFF12121A),
                  style: const TextStyle(color: Colors.white),
                  isExpanded: true,
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: Color(0xFF0A0A0F),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: Icon(Icons.compare_arrows, color: Colors.white38, size: 20),
                    labelText: 'Status',
                    labelStyle: TextStyle(color: Colors.white54),
                  ),
                  items: QuoteStatus.values.map((status) {
                    return DropdownMenuItem(
                      value: status,
                      child: Text(
                        _quoteStatusLabel(status),
                        style: const TextStyle(color: Colors.white),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _quoteStatus = val);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _amountController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: Color(0xFF0A0A0F),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: Icon(Icons.currency_exchange, color: Colors.white38, size: 20),
                    labelText: 'Amount (optional)',
                    labelStyle: TextStyle(color: Colors.white54),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _quoteStatusLabel(QuoteStatus status) {
    switch (status) {
      case QuoteStatus.none: return 'Not a quote';
      case QuoteStatus.draft: return 'Draft';
      case QuoteStatus.sent: return 'Sent';
      case QuoteStatus.followUp: return 'Follow up';
      case QuoteStatus.won: return 'Won';
      case QuoteStatus.lost: return 'Lost';
    }
  }

  String _repeatLabel(RepeatRule rule) {
    switch (rule) {
      case RepeatRule.none: return 'Does not repeat';
      case RepeatRule.daily: return 'Daily';
      case RepeatRule.weekly: return 'Weekly';
      case RepeatRule.monthly: return 'Monthly';
    }
  }

  Widget _buildProjectField(BuildContext context) {
    final projects = ref.watch(projectsProvider).valueOrNull ?? const [];
    final selectedIndex = projects.indexWhere((p) => p.id == _projectId);
    final selectedValue = selectedIndex >= 0 ? projects[selectedIndex].id : _projectId;

    return DropdownButtonFormField<String>(
      key: ValueKey(selectedValue ?? _noProjectOption),
      initialValue: selectedValue ?? _noProjectOption,
      dropdownColor: const Color(0xFF12121A),
      style: const TextStyle(color: Colors.white),
      isExpanded: true,
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFF12121A),
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: Colors.white54),
        prefixIcon: _projectName == null
            ? const Icon(Icons.folder_outlined, color: Colors.white38, size: 20)
            : const Icon(Icons.folder, color: Color(0xFF9D4EDD), size: 20),
        labelText: 'Project',
        labelStyle: const TextStyle(color: Colors.white70),
      ),
      items: [
        const DropdownMenuItem(
          value: _noProjectOption,
          child: Text('No project'),
        ),
        ...projects.map((project) {
          return DropdownMenuItem(
            value: project.id,
            child: Text(
              project.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white),
            ),
          );
        }),
        const DropdownMenuItem(
          value: _newProjectOption,
          child: Row(
            children: [
              Icon(Icons.add, color: Color(0xFF9D4EDD), size: 18),
              SizedBox(width: 8),
              Text(
                'Create new project...',
                style: TextStyle(color: Color(0xFF9D4EDD)),
              ),
            ],
          ),
        ),
      ],
      onChanged: (value) async {
        if (value == null) return;
        if (value == _newProjectOption) {
          final userId = ref.read(currentUserIdProvider);
          if (userId == null) return;
          final name = await _promptNewProject(context);
          if (name == null || name.isEmpty) return;
          final repo = ref.read(projectRepositoryProvider);
          final project = await repo.createProject(userId, name);
          if (project != null && mounted) {
            ref.invalidate(projectsProvider);
            setState(() {
              _projectId = project.id;
              _projectName = project.name;
            });
          }
        } else if (value == _noProjectOption) {
          setState(() {
            _projectId = null;
            _projectName = null;
          });
        } else {
          Project? project;
          for (final p in projects) {
            if (p.id == value) {
              project = p;
              break;
            }
          }
          setState(() {
            _projectId = value;
            _projectName = project?.name;
          });
        }
      },
    );
  }
}

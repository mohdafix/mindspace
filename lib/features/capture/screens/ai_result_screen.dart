import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/ai_models.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/models/memory_model.dart';
import 'package:mindspace/features/capture/providers/capture_provider.dart';
import 'package:mindspace/core/services/notification_service.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/mind/providers/mind_provider.dart';
import 'package:mindspace/features/projects/providers/project_provider.dart';
import 'package:go_router/go_router.dart';

class AiResultScreen extends ConsumerStatefulWidget {
  final AiAnalysisResult result;

  const AiResultScreen({super.key, required this.result});

  @override
  ConsumerState<AiResultScreen> createState() => _AiResultScreenState();
}

class _AiResultScreenState extends ConsumerState<AiResultScreen> {
  late List<AiSuggestedTask> _tasks;
  late List<AiSuggestedMemory> _memories;
  late String _conversationContext;
  final List<String> _conversation = [];
  bool _isSaving = false;
  bool _isFollowingUp = false;

  @override
  void initState() {
    super.initState();
    _tasks = List.of(widget.result.suggestedTasks);
    _memories = List.of(widget.result.suggestedMemories);
    _conversationContext = widget.result.rawResponse ?? '';
  }

  Future<void> _saveToMindspace() async {
    final userId = ref.read(authStateProvider).valueOrNull?.uid;
    if (userId == null) return;

    setState(() => _isSaving = true);

    try {
      final taskRepo = ref.read(taskRepositoryProvider);
      final mindRepo = ref.read(mindRepositoryProvider);
      final projectRepo = ref.read(projectRepositoryProvider);

      for (final t in _tasks) {
        if (!t.selected) continue;
        String? projectId;
        if (t.suggestedProject != null) {
          final project = await projectRepo.getOrCreateProject(userId, t.suggestedProject!);
          projectId = project?.id;
        }
        final isQuoteLike = t.suggestedType == TaskType.followUp ||
            t.suggestedType == TaskType.payment ||
            t.suggestedType == TaskType.purchase;
        final task = Task(
          id: '',
          title: t.title,
          description: t.description,
          priority: t.suggestedPriority,
          type: t.suggestedType,
          projectId: projectId,
          dueDate: t.suggestedDueDate,
          source: 'ai',
          aiGenerated: true,
          tags: t.suggestedProject == null ? const <String>[] : <String>[t.suggestedProject!],
          status: TaskStatus.todo,
          clientName: t.suggestedClient ?? (isQuoteLike ? t.suggestedContact : null),
          amount: t.suggestedAmount,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        final taskId = await taskRepo.createTask(userId, task);
        if (t.suggestedDueDate != null) {
          _scheduleReminder(t.title, t.suggestedDueDate!, taskId);
        }
      }

      for (final m in _memories) {
        if (!m.selected) continue;
        final memoryData = {
          'title': m.title,
          'content': m.content,
          'category': m.suggestedCategory.toFirestoreString(),
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
          'confidence': m.confidence,
          'tags': [],
        };
        await mindRepo.createMemory(userId, memoryData);
      }

      if (!mounted) return;

      ref.invalidate(taskListProvider);
      ref.invalidate(todayTasksProvider);
      ref.invalidate(memoriesProvider);
      ref.invalidate(projectsProvider);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Successfully saved to Mindspace!')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save: $e')),
      );
      setState(() => _isSaving = false);
    }
  }

  void _scheduleReminder(String title, DateTime dueDate, String taskId) {
    final at = DateTime(dueDate.year, dueDate.month, dueDate.day, 9, 0);
    if (at.isBefore(DateTime.now())) return;
    NotificationService.instance.scheduleTaskReminder(
      id: dueDate.millisecondsSinceEpoch ~/ 1000,
      title: title.length > 60 ? title.substring(0, 60) : title,
      at: at,
      payload: 'task:$taskId',
    );
  }

  Future<void> _askAi() async {
    final question = await _showFollowUpDialog();
    if (question == null || question.trim().isEmpty) return;

    setState(() => _isFollowingUp = true);
    try {
      final service = ref.read(aiServiceProvider);
      final follow = await service.followUp(question.trim(), context: _conversationContext);
      if (!mounted) return;
      setState(() {
        _tasks.addAll(follow.suggestedTasks.where((t) => t.selected));
        _memories.addAll(follow.suggestedMemories.where((m) => m.selected));
        _conversation.add('You: $question');
        _conversationContext = [
          _conversationContext,
          'Follow-up: $question',
          'Added: ${follow.rawResponse ?? ''}',
        ].where((s) => s.trim().isNotEmpty).join('\n');
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Added results from follow-up. Tap a row to edit.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Follow-up failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isFollowingUp = false);
    }
  }

  Future<String?> _showFollowUpDialog() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF14141C),
        title: const Text(
          'Ask the AI more',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _QuickAskChip(label: 'What did I miss?', onTap: () => controller.text = 'What did I miss from this? Add any extra tasks or memories.'),
                _QuickAskChip(label: 'Add reminders', onTap: () => controller.text = 'Add reminder tasks for the most important items, with due dates.'),
                _QuickAskChip(label: 'Break into steps', onTap: () => controller.text = 'Break the biggest task into smaller actionable steps.'),
                _QuickAskChip(label: 'Summarize tasks', onTap: () => controller.text = 'Give me a quick summary of what I need to do.'),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Or type your own question...',
                hintStyle: const TextStyle(color: Colors.white38),
                filled: true,
                fillColor: const Color(0xFF0A0A0F),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Ask', style: TextStyle(color: Color(0xFF9D4EDD), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _editTask(int index) async {
    final task = _tasks[index];
    final updated = await showModalBottomSheet<_TaskEdit>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14141C),
      builder: (context) => _TaskEditor(task: task),
    );
    if (updated == null) return;

    setState(() {
      _tasks[index] = AiSuggestedTask(
        title: updated.title,
        description: updated.description.isEmpty ? null : updated.description,
        suggestedPriority: updated.priority,
        suggestedType: updated.type,
        suggestedDueDate: updated.dueDate,
        suggestedProject: updated.project.isEmpty ? null : updated.project,
        suggestedClient: task.suggestedClient,
        suggestedAmount: task.suggestedAmount,
        reasoning: task.reasoning,
        confidence: task.confidence,
        selected: task.selected,
      );
    });
  }

  Future<void> _editMemory(int index) async {
    final memory = _memories[index];
    final updated = await showModalBottomSheet<_MemoryEdit>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14141C),
      builder: (context) => _MemoryEditor(memory: memory),
    );
    if (updated == null) return;

    setState(() {
      _memories[index] = AiSuggestedMemory(
        title: updated.title,
        content: updated.content.isEmpty ? null : updated.content,
        suggestedCategory: updated.category,
        reasoning: memory.reasoning,
        confidence: memory.confidence,
        selected: memory.selected,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasTasks = _tasks.isNotEmpty;
    final hasMemories = _memories.isNotEmpty;
    final noResults = !hasTasks && !hasMemories;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        title: const Text('Analysis Results'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: noResults
          ? const Center(
              child: Text(
                'No tasks or memories found.',
                style: TextStyle(color: Colors.white54),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (hasTasks) ...[
                  const Text('TASKS', style: TextStyle(color: Color(0xFF9D4EDD), fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...List.generate(_tasks.length, (i) => _suggestedTaskTile(i)),
                  const SizedBox(height: 24),
                ],
                if (hasMemories) ...[
                  const Text('MEMORIES', style: TextStyle(color: Color(0xFF9D4EDD), fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...List.generate(_memories.length, (i) => _suggestedMemoryTile(i)),
                ],
                const SizedBox(height: 24),
                if (_conversation.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF14141C),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.chat_outlined, size: 16, color: Color(0xFF9D4EDD)),
                            SizedBox(width: 6),
                            Text(
                              'Conversation',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ..._conversation.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              entry,
                              style: const TextStyle(color: Colors.white54, fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                OutlinedButton.icon(
                  onPressed: _isFollowingUp ? null : _askAi,
                  icon: _isFollowingUp
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70))
                      : const Icon(Icons.auto_awesome, size: 18, color: Color(0xFF9D4EDD)),
                  label: Text(
                    _isFollowingUp ? 'Asking...' : 'Ask AI a follow-up',
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    side: const BorderSide(color: Colors.white24),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _isSaving ? null : _saveToMindspace,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF9D4EDD),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isSaving
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Save to Mindspace', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Tap a row to edit it',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ],
            ),
    );
  }

  Widget _suggestedTaskTile(int index) {
    final task = _tasks[index];
    final subtitleParts = <String>[
      if (task.suggestedDueDate != null)
        'Due: ${task.suggestedDueDate.toString().split(' ')[0]}'
      else
        'No due date',
      'Priority: ${task.suggestedPriority.name}',
      'Type: ${task.suggestedType.name}',
      if (task.suggestedProject != null) 'Project: ${task.suggestedProject}',
      if (task.suggestedClient != null) 'Client: ${task.suggestedClient}',
      if (task.suggestedAmount != null)
        'Amount: R ${task.suggestedAmount!.toStringAsFixed(2)}',
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF14141C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: task.selected ? const Color(0xFF9D4EDD).withValues(alpha: 0.4) : Colors.white12),
      ),
      child: Row(
        children: [
          Checkbox(
            value: task.selected,
            onChanged: (val) => setState(() => task.selected = val ?? false),
            activeColor: const Color(0xFF9D4EDD),
            checkColor: Colors.white,
          ),
          Expanded(
            child: InkWell(
              onTap: () => _editTask(index),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                    if (task.description != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        task.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      subtitleParts.join(' • '),
                      style: const TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                    if (task.reasoning != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.lightbulb_outline, size: 12, color: Color(0xFFF4A951)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              task.reasoning!,
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 4),
                    const Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 13, color: Color(0xFF9D4EDD)),
                        SizedBox(width: 4),
                        Text('Edit', style: TextStyle(color: Color(0xFF9D4EDD), fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _tasks.removeAt(index)),
            icon: const Icon(Icons.close, size: 18, color: Colors.white38),
          ),
        ],
      ),
    );
  }

  Widget _suggestedMemoryTile(int index) {
    final memory = _memories[index];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF14141C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: memory.selected ? const Color(0xFF9D4EDD).withValues(alpha: 0.4) : Colors.white12),
      ),
      child: Row(
        children: [
          Checkbox(
            value: memory.selected,
            onChanged: (val) => setState(() => memory.selected = val ?? false),
            activeColor: const Color(0xFF9D4EDD),
            checkColor: Colors.white,
          ),
          Expanded(
            child: InkWell(
              onTap: () => _editMemory(index),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      memory.title,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                    if (memory.content != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        memory.content!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.category_outlined, size: 11, color: Colors.white38),
                        const SizedBox(width: 4),
                        Text(
                          'Category: ${memory.suggestedCategory.name}',
                          style: const TextStyle(color: Colors.white38, fontSize: 11),
                        ),
                      ],
                    ),
                    if (memory.reasoning != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.lightbulb_outline, size: 12, color: Color(0xFFF4A951)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              memory.reasoning!,
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 4),
                    const Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 13, color: Color(0xFF9D4EDD)),
                        SizedBox(width: 4),
                        Text('Edit', style: TextStyle(color: Color(0xFF9D4EDD), fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _memories.removeAt(index)),
            icon: const Icon(Icons.close, size: 18, color: Colors.white38),
          ),
        ],
      ),
    );
  }
}

/// Task editor bottom sheet. Returns the edited values via Navigator.pop.
class _TaskEditor extends StatefulWidget {
  final AiSuggestedTask task;
  const _TaskEditor({required this.task});

  @override
  State<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<_TaskEditor> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _projectController;
  late TaskPriority _priority;
  late TaskType _type;
  DateTime? _dueDate;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _descriptionController = TextEditingController(text: widget.task.description ?? '');
    _projectController = TextEditingController(text: widget.task.suggestedProject ?? '');
    _priority = widget.task.suggestedPriority;
    _type = widget.task.suggestedType;
    _dueDate = widget.task.suggestedDueDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _projectController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Edit Task', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            _field(
              controller: _titleController,
              hint: 'Title',
              icon: Icons.title,
            ),
            const SizedBox(height: 12),
            _field(
              controller: _descriptionController,
              hint: 'Description (optional)',
              icon: Icons.notes,
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            _field(
              controller: _projectController,
              hint: 'Project / tag (optional)',
              icon: Icons.folder_outlined,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Priority', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<TaskPriority>(
                    initialValue: _priority,
                    dropdownColor: const Color(0xFF14141C),
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: _dropdownDecoration(),
                    items: TaskPriority.values.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
                    onChanged: (v) => setState(() => _priority = v ?? _priority),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Type', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<TaskType>(
                    initialValue: _type,
                    dropdownColor: const Color(0xFF14141C),
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: _dropdownDecoration(),
                    items: TaskType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.name))).toList(),
                    onChanged: (v) => setState(() => _type = v ?? _type),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Due date', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const Spacer(),
                if (_dueDate != null)
                  Text(
                    _dueDate.toString().split(' ')[0],
                    style: const TextStyle(color: Colors.white),
                  ),
                IconButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _dueDate ?? DateTime.now(),
                      firstDate: DateTime.now().subtract(const Duration(days: 30)),
                      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
                    );
                    if (picked != null) setState(() => _dueDate = picked);
                  },
                  icon: const Icon(Icons.calendar_month_outlined, color: Color(0xFF9D4EDD)),
                ),
                if (_dueDate != null)
                  IconButton(
                    onPressed: () => setState(() => _dueDate = null),
                    icon: const Icon(Icons.clear, color: Colors.white38, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white24),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final title = _titleController.text.trim();
                      if (title.isEmpty) return;
                      Navigator.pop(
                        context,
                        _TaskEdit(
                          title: title,
                          description: _descriptionController.text.trim(),
                          priority: _priority,
                          type: _type,
                          dueDate: _dueDate,
                          project: _projectController.text.trim(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF9D4EDD),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38),
        prefixIcon: Icon(icon, color: Colors.white38, size: 20),
        filled: true,
        fillColor: const Color(0xFF0A0A0F),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  InputDecoration _dropdownDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: const Color(0xFF0A0A0F),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }
}

class _TaskEdit {
  final String title;
  final String description;
  final TaskPriority priority;
  final TaskType type;
  final DateTime? dueDate;
  final String project;
  const _TaskEdit({
    required this.title,
    required this.description,
    required this.priority,
    required this.type,
    this.dueDate,
    required this.project,
  });
}

/// Memory editor bottom sheet.
class _MemoryEditor extends StatefulWidget {
  final AiSuggestedMemory memory;
  const _MemoryEditor({required this.memory});

  @override
  State<_MemoryEditor> createState() => _MemoryEditorState();
}

class _MemoryEditorState extends State<_MemoryEditor> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late MemoryCategory _category;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.memory.title);
    _contentController = TextEditingController(text: widget.memory.content ?? '');
    _category = widget.memory.suggestedCategory;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Edit Memory', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Title',
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.title, color: Colors.white38, size: 20),
              filled: true,
              fillColor: const Color(0xFF0A0A0F),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _contentController,
            maxLines: 4,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Content (optional)',
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.notes, color: Colors.white38, size: 20),
              filled: true,
              fillColor: const Color(0xFF0A0A0F),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('Category', style: TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(width: 16),
              Expanded(
                child: DropdownButtonFormField<MemoryCategory>(
                  initialValue: _category,
                  dropdownColor: const Color(0xFF14141C),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFF0A0A0F),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: MemoryCategory.values
                      .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: const BorderSide(color: Colors.white24),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final title = _titleController.text.trim();
                    if (title.isEmpty) return;
                    Navigator.pop(
                      context,
                      _MemoryEdit(
                        title: title,
                        content: _contentController.text.trim(),
                        category: _category,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF9D4EDD),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MemoryEdit {
  final String title;
  final String content;
  final MemoryCategory category;
  const _MemoryEdit({
    required this.title,
    required this.content,
    required this.category,
  });
}

class _QuickAskChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _QuickAskChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A24),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ),
    );
  }
}
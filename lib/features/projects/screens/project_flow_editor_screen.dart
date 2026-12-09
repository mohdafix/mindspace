import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/project_flow_model.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/projects/providers/project_provider.dart';

/// Full-page editor for a project's flow stages.
/// Allows reorder, edit, add, and delete of stages.
class ProjectFlowEditorScreen extends ConsumerStatefulWidget {
  final String projectId;

  const ProjectFlowEditorScreen({super.key, required this.projectId});

  @override
  ConsumerState<ProjectFlowEditorScreen> createState() =>
      _ProjectFlowEditorScreenState();
}

class _ProjectFlowEditorScreenState
    extends ConsumerState<ProjectFlowEditorScreen> {
  List<ProjectFlowStage> _stages = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStages();
  }

  Future<void> _loadStages() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final repo = ref.read(projectFlowRepositoryProvider);
    final stages = await repo.getFlowStages(userId, widget.projectId);
    setState(() {
      _stages = stages;
      _loading = false;
    });
  }

  Future<void> _saveReorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    setState(() {
      final stage = _stages.removeAt(oldIndex);
      _stages.insert(newIndex, stage);
    });
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final repo = ref.read(projectFlowRepositoryProvider);
    await repo.reorderFlowStages(
        userId, widget.projectId, _stages.map((s) => s.id).toList());
    ref.invalidate(projectFlowProvider(widget.projectId));
  }

  Future<void> _editStage(ProjectFlowStage stage) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FlowStageEditSheet(
        stage: stage,
        projectId: widget.projectId,
        onSaved: _loadStages,
      ),
    );
  }

  Future<void> _addStage() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final repo = ref.read(projectFlowRepositoryProvider);
    final now = DateTime.now();
    final newStage = ProjectFlowStage(
      id: '',
      order: _stages.length + 1,
      label: 'New Stage',
      createdAt: now,
    );
    await repo.addFlowStage(userId, widget.projectId, newStage);
    await _loadStages();
    ref.invalidate(projectFlowProvider(widget.projectId));
  }

  Future<void> _deleteStage(ProjectFlowStage stage) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkSurfaceLight,
        title: const Text('Delete Stage', style: TextStyle(color: Colors.white)),
        content: Text('Delete "${stage.label}"?',
            style: const TextStyle(color: AppColors.darkTextSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed != true) return;
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final repo = ref.read(projectFlowRepositoryProvider);
    await repo.deleteFlowStage(userId, widget.projectId, stage.id);
    await _loadStages();
    ref.invalidate(projectFlowProvider(widget.projectId));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Edit Project Flow',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Stage',
            onPressed: _addStage,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _stages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('No stages yet.',
                          style: TextStyle(color: AppColors.darkTextSecondary)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _addStage,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Stage'),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryPurple),
                      ),
                    ],
                  ),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: _stages.length,
                  onReorder: _saveReorder,
                  itemBuilder: (context, index) {
                    final stage = _stages[index];
                    return _FlowStageTile(
                      key: ValueKey(stage.id),
                      stage: stage,
                      onTap: () => _editStage(stage),
                      onDelete: () => _deleteStage(stage),
                    );
                  },
                ),
    );
  }
}

class _FlowStageTile extends StatelessWidget {
  final ProjectFlowStage stage;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _FlowStageTile(
      {super.key, required this.stage, required this.onTap, required this.onDelete});

  Color get _statusColor {
    switch (stage.status) {
      case 'completed':
        return Colors.green;
      case 'active':
        return AppColors.primaryPurple;
      default:
        return AppColors.darkTextSecondary;
    }
  }

  String get _statusIcon {
    switch (stage.status) {
      case 'completed':
        return '✓';
      case 'active':
        return '●';
      default:
        return '○';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: AppColors.darkSurfaceLight,
      child: ListTile(
        leading: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _statusColor.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(_statusIcon,
                style: TextStyle(color: _statusColor, fontSize: 14)),
          ),
        ),
        title: Text(stage.label,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
        subtitle: stage.notes != null && stage.notes!.isNotEmpty
            ? Text(stage.notes!,
                style: const TextStyle(
                    color: AppColors.darkTextSecondary, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis)
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.delete_outline,
                  size: 18, color: AppColors.darkTextSecondary),
              onPressed: onDelete,
              tooltip: 'Delete',
            ),
            const Icon(Icons.drag_handle, color: AppColors.darkTextSecondary),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

class _FlowStageEditSheet extends ConsumerStatefulWidget {
  final ProjectFlowStage stage;
  final String projectId;
  final VoidCallback onSaved;

  const _FlowStageEditSheet(
      {required this.stage, required this.projectId, required this.onSaved});

  @override
  ConsumerState<_FlowStageEditSheet> createState() =>
      _FlowStageEditSheetState();
}

class _FlowStageEditSheetState extends ConsumerState<_FlowStageEditSheet> {
  late TextEditingController _labelCtrl;
  late TextEditingController _notesCtrl;
  late String _status;

  @override
  void initState() {
    super.initState();
    _labelCtrl = TextEditingController(text: widget.stage.label);
    _notesCtrl = TextEditingController(text: widget.stage.notes ?? '');
    _status = widget.stage.status;
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final repo = ref.read(projectFlowRepositoryProvider);
    final updated = widget.stage.copyWith(
      label: _labelCtrl.text.trim(),
      status: _status,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      completedAt: _status == 'completed' ? DateTime.now() : null,
    );
    await repo.updateFlowStage(userId, widget.projectId, updated);
    widget.onSaved();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          top: 20,
          left: 20,
          right: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.darkTextSecondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Edit Stage',
                  style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              const Spacer(),
              TextButton(
                  onPressed: _save,
                  child: Text('Save',
                      style: TextStyle(color: theme.colorScheme.primary))),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _labelCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Stage Name',
              labelStyle: TextStyle(color: AppColors.darkTextSecondary),
              enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.darkSurfaceLight)),
              focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.primaryPurple)),
            ),
          ),
          const SizedBox(height: 16),
          Text('Status',
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: AppColors.darkTextSecondary)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['pending', 'active', 'completed'].map((s) {
              return ChoiceChip(
                label: Text(s[0].toUpperCase() + s.substring(1)),
                selected: _status == s,
                onSelected: (_) => setState(() => _status = s),
                selectedColor: AppColors.primaryPurple,
                backgroundColor: AppColors.darkSurfaceLight,
                labelStyle: TextStyle(
                    color: _status == s ? Colors.white : AppColors.darkTextSecondary),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _notesCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              labelStyle: TextStyle(color: AppColors.darkTextSecondary),
              enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.darkSurfaceLight)),
              focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.primaryPurple)),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

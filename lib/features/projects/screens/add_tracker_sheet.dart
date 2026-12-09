import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/tracker_model.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/projects/providers/project_provider.dart';

/// Bottom sheet for adding a new Tracker to a project.
class AddTrackerSheet extends ConsumerStatefulWidget {
  final String projectId;

  const AddTrackerSheet({super.key, required this.projectId});

  @override
  ConsumerState<AddTrackerSheet> createState() => _AddTrackerSheetState();
}

class _AddTrackerSheetState extends ConsumerState<AddTrackerSheet> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  String _format = 'checklist';
  final List<String> _statusOptions = ['Not Started', 'In Progress', 'Done'];
  final List<TrackerColumn> _columns = [];
  bool _saving = false;

  final List<({String value, String label, String icon})> _formats = [
    (value: 'checklist', label: 'Checklist', icon: '☑'),
    (value: 'status_list', label: 'Status List', icon: '◉'),
    (value: 'progress_list', label: 'Progress List', icon: '▓'),
    (value: 'table', label: 'Table', icon: '⊞'),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);

    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      setState(() => _saving = false);
      return;
    }

    final existingTrackers = ref.read(trackersProvider(widget.projectId)).valueOrNull ?? [];
    final nextOrder = existingTrackers.length + 1;
    final now = DateTime.now();

    final tracker = Tracker(
      id: '',
      name: name,
      description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
      format: _format,
      order: nextOrder,
      columns: _columns,
      statusOptions: _statusOptions,
      createdAt: now,
      updatedAt: now,
    );

    final repo = ref.read(trackerRepositoryProvider);
    await repo.createTracker(userId, widget.projectId, tracker);
    ref.invalidate(trackersProvider(widget.projectId));

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.darkTextSecondary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    Text('Add Tracker',
                        style: theme.textTheme.titleLarge
                            ?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    TextButton(
                      onPressed: _saving ? null : _save,
                      child: Text('Save', style: TextStyle(color: theme.colorScheme.primary)),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.darkSurfaceLight, height: 1),
              // Content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Name
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Tracker Name *',
                        labelStyle: TextStyle(color: AppColors.darkTextSecondary),
                        enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: AppColors.darkSurfaceLight)),
                        focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: AppColors.primaryPurple)),
                      ),
                      autofocus: true,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _descController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                        labelStyle: TextStyle(color: AppColors.darkTextSecondary),
                        enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: AppColors.darkSurfaceLight)),
                        focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: AppColors.primaryPurple)),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Format selector
                    Text('Format',
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: AppColors.darkTextSecondary)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _formats.map((f) {
                        final selected = _format == f.value;
                        return ChoiceChip(
                          label: Text('${f.icon} ${f.label}'),
                          selected: selected,
                          onSelected: (_) => setState(() => _format = f.value),
                          selectedColor: AppColors.primaryPurple,
                          backgroundColor: AppColors.darkSurfaceLight,
                          labelStyle: TextStyle(
                              color: selected ? Colors.white : AppColors.darkTextSecondary),
                        );
                      }).toList(),
                    ),
                    // Status options (for status_list and progress_list)
                    if (_format == 'status_list' || _format == 'progress_list') ...[
                      const SizedBox(height: 24),
                      Text('Status Options',
                          style: theme.textTheme.labelLarge
                              ?.copyWith(color: AppColors.darkTextSecondary)),
                      const SizedBox(height: 8),
                      ..._statusOptions.asMap().entries.map((e) => _StatusOptionRow(
                            value: e.value,
                            onChanged: (v) {
                              setState(() => _statusOptions[e.key] = v);
                            },
                            onDelete: _statusOptions.length > 2
                                ? () => setState(() => _statusOptions.removeAt(e.key))
                                : null,
                          )),
                      TextButton.icon(
                        onPressed: () =>
                            setState(() => _statusOptions.add('New Status')),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add Status'),
                        style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryPurple),
                      ),
                    ],
                    // Table columns editor
                    if (_format == 'table' || _format == 'custom') ...[
                      const SizedBox(height: 24),
                      Text('Columns',
                          style: theme.textTheme.labelLarge
                              ?.copyWith(color: AppColors.darkTextSecondary)),
                      const SizedBox(height: 8),
                      if (_columns.isEmpty)
                        Text('No columns yet. Add columns below.',
                            style: const TextStyle(
                                color: AppColors.darkTextSecondary, fontSize: 13)),
                      ..._columns.asMap().entries.map((e) => _ColumnRow(
                            column: e.value,
                            onDelete: () =>
                                setState(() => _columns.removeAt(e.key)),
                          )),
                      TextButton.icon(
                        onPressed: () => setState(() => _columns.add(TrackerColumn(
                              key: 'col_${_columns.length}',
                              label: 'Column ${_columns.length + 1}',
                              type: 'text',
                              order: _columns.length,
                            ))),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add Column'),
                        style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryPurple),
                      ),
                    ],
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatusOptionRow extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final VoidCallback? onDelete;

  const _StatusOptionRow(
      {required this.value, required this.onChanged, this.onDelete});

  @override
  State<_StatusOptionRow> createState() => _StatusOptionRowState();
}

class _StatusOptionRowState extends State<_StatusOptionRow> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _ctrl,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: const InputDecoration(
              isDense: true,
              enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.darkSurfaceLight)),
              focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.primaryPurple)),
            ),
            onChanged: widget.onChanged,
          ),
        ),
        if (widget.onDelete != null)
          IconButton(
            icon: const Icon(Icons.close, size: 16, color: AppColors.darkTextSecondary),
            onPressed: widget.onDelete,
            padding: EdgeInsets.zero,
          ),
      ],
    );
  }
}

class _ColumnRow extends StatelessWidget {
  final TrackerColumn column;
  final VoidCallback onDelete;

  const _ColumnRow({required this.column, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(column.label,
                style: const TextStyle(color: Colors.white, fontSize: 14)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.darkSurfaceLight,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(column.type,
                style: const TextStyle(
                    color: AppColors.darkTextSecondary, fontSize: 11)),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 16, color: AppColors.darkTextSecondary),
            onPressed: onDelete,
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

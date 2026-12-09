import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/tracker_model.dart';
import 'package:mindspace/core/models/tracker_entry_model.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/projects/providers/project_provider.dart';

/// Context-aware bottom sheet for editing a tracker entry.
/// Renders differently based on the tracker format.
class EntryEditSheet extends ConsumerStatefulWidget {
  final String projectId;
  final Tracker tracker;
  final TrackerEntry entry;

  const EntryEditSheet({
    super.key,
    required this.projectId,
    required this.tracker,
    required this.entry,
  });

  @override
  ConsumerState<EntryEditSheet> createState() => _EntryEditSheetState();
}

class _EntryEditSheetState extends ConsumerState<EntryEditSheet> {
  late String? _status;
  late bool _isDone;
  late double _progressPercent;
  late Map<String, dynamic> _data;
  late String _notes;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _status = widget.entry.status ??
        (widget.tracker.statusOptions.isNotEmpty
            ? widget.tracker.statusOptions.first
            : null);
    _isDone = widget.entry.isDone ?? false;
    _progressPercent = widget.entry.progressPercent ?? 0;
    _data = Map<String, dynamic>.from(widget.entry.data);
    _notes = widget.entry.notes ?? '';
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      setState(() => _saving = false);
      return;
    }

    final updated = widget.entry.copyWith(
      isDone: widget.tracker.format == 'checklist' ? _isDone : null,
      status: (widget.tracker.format == 'status_list' ||
              widget.tracker.format == 'progress_list' ||
              widget.tracker.format == 'table' ||
              widget.tracker.format == 'custom')
          ? _status
          : null,
      progressPercent:
          widget.tracker.format == 'progress_list' ? _progressPercent : null,
      data: _data,
      notes: _notes.isEmpty ? null : _notes,
      updatedAt: DateTime.now(),
    );

    final repo = ref.read(trackerEntryRepositoryProvider);
    await repo.updateEntry(userId, widget.projectId, widget.tracker.id, updated);

    // Recalculate tracker completion
    final trackerRepo = ref.read(trackerRepositoryProvider);
    await trackerRepo.recalculateTrackerCompletion(
      userId,
      widget.projectId,
      widget.tracker.id,
      widget.tracker.format,
      widget.tracker.statusOptions,
    );
    await trackerRepo.recalculateProjectProgress(userId, widget.projectId);

    ref.invalidate(trackerEntriesProvider((widget.projectId, widget.tracker.id)));
    ref.invalidate(trackersProvider(widget.projectId));
    ref.invalidate(projectsProvider);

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
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          top: 16,
          left: 20,
          right: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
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
          // Header
          Row(
            children: [
              Expanded(
                child: Text(widget.entry.label,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              TextButton(
                onPressed: _saving ? null : _save,
                child: Text('Save',
                    style: TextStyle(color: theme.colorScheme.primary)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Format-specific fields
          if (widget.tracker.format == 'checklist') ...[
            SwitchListTile(
              value: _isDone,
              onChanged: (v) => setState(() => _isDone = v),
              title: const Text('Completed', style: TextStyle(color: Colors.white)),
              activeThumbColor: AppColors.primaryPurple,
              contentPadding: EdgeInsets.zero,
            ),
          ] else if (widget.tracker.format == 'status_list' ||
              widget.tracker.format == 'progress_list') ...[
            Text('Status',
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: AppColors.darkTextSecondary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: widget.tracker.statusOptions.map((s) {
                final selected = _status == s;
                return ChoiceChip(
                  label: Text(s),
                  selected: selected,
                  onSelected: (_) => setState(() => _status = s),
                  selectedColor: AppColors.primaryPurple,
                  backgroundColor: AppColors.darkSurfaceLight,
                  labelStyle: TextStyle(
                      color: selected ? Colors.white : AppColors.darkTextSecondary,
                      fontSize: 12),
                );
              }).toList(),
            ),
            if (widget.tracker.format == 'progress_list') ...[
              const SizedBox(height: 16),
              Text('Progress: ${_progressPercent.round()}%',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: AppColors.darkTextSecondary)),
              Slider(
                value: _progressPercent,
                min: 0,
                max: 100,
                divisions: 20,
                activeColor: AppColors.primaryPurple,
                onChanged: (v) => setState(() => _progressPercent = v),
              ),
            ],
          ] else if (widget.tracker.format == 'table' ||
              widget.tracker.format == 'custom') ...[
            ...widget.tracker.columns.map((col) => _TableFieldRow(
                  column: col,
                  value: _data[col.key],
                  onChanged: (v) => setState(() => _data[col.key] = v),
                  statusOptions: widget.tracker.statusOptions,
                )),
          ],
          const SizedBox(height: 16),
          // Notes
          TextFormField(
            initialValue: _notes,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              labelStyle: TextStyle(color: AppColors.darkTextSecondary),
              enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.darkSurfaceLight)),
              focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.primaryPurple)),
            ),
            onChanged: (v) => _notes = v,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _TableFieldRow extends StatelessWidget {
  final TrackerColumn column;
  final dynamic value;
  final ValueChanged<dynamic> onChanged;
  final List<String> statusOptions;

  const _TableFieldRow({
    required this.column,
    required this.value,
    required this.onChanged,
    required this.statusOptions,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (column.type == 'boolean') {
      return SwitchListTile(
        value: value == true,
        onChanged: onChanged,
        title: Text(column.label, style: const TextStyle(color: Colors.white, fontSize: 14)),
        activeThumbColor: AppColors.primaryPurple,
        contentPadding: EdgeInsets.zero,
        dense: true,
      );
    }
    if (column.type == 'status') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(column.label,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: AppColors.darkTextSecondary)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: statusOptions.map((s) {
                final sel = value == s;
                return ChoiceChip(
                  label: Text(s),
                  selected: sel,
                  onSelected: (_) => onChanged(s),
                  selectedColor: AppColors.primaryPurple,
                  backgroundColor: AppColors.darkSurfaceLight,
                  labelStyle: TextStyle(
                      color: sel ? Colors.white : AppColors.darkTextSecondary,
                      fontSize: 12),
                );
              }).toList(),
            ),
          ],
        ),
      );
    }
    // text or number
    return TextFormField(
      initialValue: value?.toString() ?? '',
      style: const TextStyle(color: Colors.white, fontSize: 14),
      keyboardType:
          column.type == 'number' ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: column.label,
        labelStyle: const TextStyle(color: AppColors.darkTextSecondary),
        enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.darkSurfaceLight)),
        focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.primaryPurple)),
      ),
      onChanged: (v) =>
          onChanged(column.type == 'number' ? (double.tryParse(v) ?? v) : v),
    );
  }
}

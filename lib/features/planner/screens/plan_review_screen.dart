import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindspace/core/models/ai_models.dart';
import 'package:mindspace/features/planner/providers/planner_provider.dart';

/// Review + approve screen for an AI-generated daily plan.
/// Mirrors the capture review UX: the plan is a *suggestion* the user
/// confirms, edits, or reorders before it is saved.
class PlanReviewScreen extends ConsumerStatefulWidget {
  const PlanReviewScreen({super.key});

  @override
  ConsumerState<PlanReviewScreen> createState() => _PlanReviewScreenState();
}

class _PlanReviewScreenState extends ConsumerState<PlanReviewScreen> {
  late List<PlannedBlock> _blocks;
  bool _initialized = false;
  bool _isSaving = false;

  void _init(AsyncValue<AiPlanningResult?> state) {
    final result = state.valueOrNull;
    if (result == null) return;
    _blocks = List<PlannedBlock>.from(result.plannedBlocks);
    _initialized = true;
  }

  void _move(int index, int delta) {
    final newIndex = index + delta;
    if (newIndex < 0 || newIndex >= _blocks.length) return;
    setState(() {
      final block = _blocks.removeAt(index);
      _blocks.insert(newIndex, block);
    });
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await ref.read(planProvider.notifier).savePlan(blocks: _blocks);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Plan saved. Have a productive day!')),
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

  @override
  Widget build(BuildContext context) {
    final planState = ref.watch(planProvider);
    if (!_initialized) _init(planState);

    final result = planState.valueOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        title: const Text('Your Plan'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: result == null
          ? Center(
              child: planState.isLoading
                  ? const CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF9D4EDD))
                  : const Text(
                      'No plan available.',
                      style: TextStyle(color: Colors.white54),
                    ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _modeLabel(result.mode),
                if (result.observations.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('OBSERVATIONS', style: TextStyle(color: Color(0xFF9D4EDD), fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 8),
                  ...result.observations.map((o) =>
                      _Bullet(text: o, icon: Icons.visibility_outlined)),
                ],
                if (result.suggestions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('SUGGESTIONS', style: TextStyle(color: Color(0xFF9D4EDD), fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 8),
                  ...result.suggestions.map((s) =>
                      _Bullet(text: s, icon: Icons.lightbulb_outline)),
                ],
                const SizedBox(height: 16),
                const Text('PLANNED ITEMS', style: TextStyle(color: Color(0xFF9D4EDD), fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 8),
                if (_blocks.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('No items were planned.', style: TextStyle(color: Colors.white54)),
                  )
                else
                  ..._blocks.asMap().entries.map((entry) {
                    final index = entry.key;
                    final block = entry.value;
                    return _BlockTile(
                      block: block,
                      onToggle: (v) => setState(() => block.selected = v ?? false),
                      onMoveUp: index > 0 ? () => _move(index, -1) : null,
                      onMoveDown: index < _blocks.length - 1 ? () => _move(index, 1) : null,
                    );
                  }),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF9D4EDD),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isSaving
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Approve & Save Plan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
    );
  }

  Widget _modeLabel(PlanMode mode) {
    return Row(
      children: [
        Icon(mode == PlanMode.timeBlocked ? Icons.schedule : Icons.list_alt,
            size: 18, color: const Color(0xFF9D4EDD)),
        const SizedBox(width: 8),
        Text(
          mode == PlanMode.timeBlocked
              ? 'Time-blocked schedule generated by AI'
              : 'Priority-ordered list generated by AI',
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
      ],
    );
  }
}

class _BlockTile extends StatelessWidget {
  final PlannedBlock block;
  final ValueChanged<bool?> onToggle;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  const _BlockTile({
    required this.block,
    required this.onToggle,
    this.onMoveUp,
    this.onMoveDown,
  });

  @override
  Widget build(BuildContext context) {
    final timeText = block.startTime != null && block.endTime != null
        ? '${_fmt(block.startTime!)} - ${_fmt(block.endTime!)}'
        : null;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Checkbox(
            value: block.selected,
            onChanged: onToggle,
            activeColor: const Color(0xFF9D4EDD),
            checkColor: Colors.white,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  block.title,
                  style: TextStyle(
                    color: block.selected ? Colors.white : Colors.white38,
                    fontWeight: FontWeight.w600,
                    decoration: block.selected ? null : TextDecoration.lineThrough,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    ?timeText,
                    block.priority.name,
                    block.type.name,
                  ].join(' • '),
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                if (block.rationale != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    block.rationale!,
                    style: const TextStyle(color: Colors.white38, fontSize: 11, fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),
          if (onMoveUp != null) IconButton(icon: const Icon(Icons.keyboard_arrow_up, color: Colors.white54), onPressed: onMoveUp),
          if (onMoveDown != null) IconButton(icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54), onPressed: onMoveDown),
        ],
      ),
    );
  }

  String _fmt(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _Bullet extends StatelessWidget {
  final String text;
  final IconData icon;

  const _Bullet({required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF9D4EDD)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

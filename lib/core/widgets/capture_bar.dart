import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindspace/core/services/ai_service.dart';
import 'package:mindspace/features/capture/providers/capture_provider.dart';
import 'package:mindspace/features/capture/providers/mind_context_provider.dart';
import 'package:mindspace/features/capture/screens/ai_result_screen.dart';
import 'package:mindspace/features/capture/screens/capture_sheet.dart';

class CaptureBar extends ConsumerStatefulWidget {
  const CaptureBar({super.key});

  @override
  ConsumerState<CaptureBar> createState() => _CaptureBarState();
}

class _CaptureBarState extends ConsumerState<CaptureBar> {
  final TextEditingController _textController = TextEditingController();
  bool _isAnalyzing = false;
  bool _concise = false;
  CapturePreset _selectedPreset = CapturePreset.auto;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _analyzeText() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isAnalyzing = true);

    try {
      final aiService = ref.read(aiServiceProvider);
      final result = await aiService.analyzeText(
        text,
        contextHints: ref.read(mindContextProvider),
        preset: _selectedPreset,
        concise: _concise,
      );

      if (!mounted) return;
      _textController.clear();
      
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => AiResultScreen(result: result)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error analyzing text: $e')),
      );
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A24),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant.withOpacity(0.2)),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: CapturePreset.values.map((p) => _PresetChip(
              preset: p,
              isSelected: _selectedPreset == p,
              onTap: () => setState(() => _selectedPreset = p),
            )).toList(),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _textController,
            maxLines: 4,
            minLines: 1,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'What\'s on your mind?',
              hintStyle: TextStyle(color: Colors.white54),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.compress_outlined, size: 14, color: Colors.white38),
              const SizedBox(width: 6),
              const Text(
                'Concise',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              const Spacer(),
              Switch(
                value: _concise,
                onChanged: (v) => setState(() => _concise = v),
                activeThumbColor: const Color(0xFF9D4EDD),
                activeTrackColor: const Color(0xFF9D4EDD).withValues(alpha: 0.4),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ),
          const SizedBox(height: 12),
Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chat_bubble_outline, color: Color(0xFF9D4EDD)),
                        onPressed: () => context.push('/chat'),
                        tooltip: 'Ask your Mind',
                      ),
                      IconButton(
                        icon: Icon(Icons.camera_alt_outlined, color: theme.colorScheme.primary),
                        onPressed: () => CaptureSheet.show(context, initialMode: CaptureMode.image),
                        tooltip: 'Add Image',
                      ),
                      IconButton(
                        icon: const Icon(Icons.mic_none, color: Colors.white54),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Voice capture coming soon')));
                        },
                        tooltip: 'Voice Memo',
                      ),
                    ],
                  ),
              ElevatedButton(
                onPressed: _isAnalyzing ? null : _analyzeText,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9D4EDD),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: _isAnalyzing 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Analyze', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final CapturePreset preset;
  final bool isSelected;
  final VoidCallback onTap;

  const _PresetChip({
    required this.preset,
    required this.isSelected,
    required this.onTap,
  });

  String get _label => switch (preset) {
    CapturePreset.auto => 'Auto',
    CapturePreset.task => 'Task',
    CapturePreset.memory => 'Memory',
    CapturePreset.note => 'Note',
  };

  IconData get _icon => switch (preset) {
    CapturePreset.auto => Icons.auto_awesome,
    CapturePreset.task => Icons.check_circle_outline,
    CapturePreset.memory => Icons.memory,
    CapturePreset.note => Icons.sticky_note_2_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF9D4EDD).withValues(alpha: 0.18) : const Color(0xFF1A1A24),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF9D4EDD) : Colors.white24,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, size: 14, color: isSelected ? const Color(0xFF9D4EDD) : Colors.white54),
            const SizedBox(width: 4),
            Text(
              _label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

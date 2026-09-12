import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mindspace/core/services/ai_service.dart';
import 'package:mindspace/core/storage/media_storage.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/capture/providers/capture_provider.dart';
import 'package:mindspace/features/capture/providers/mind_context_provider.dart';
import 'package:mindspace/features/capture/screens/ai_result_screen.dart';
import 'package:mindspace/features/mind/providers/mind_provider.dart';
import 'package:uuid/uuid.dart';

enum CaptureMode { text, image, voice }

class CaptureSheet extends ConsumerStatefulWidget {
  final CaptureMode initialMode;
  
  const CaptureSheet({super.key, this.initialMode = CaptureMode.text});
  
  static Future<void> show(BuildContext context, {CaptureMode initialMode = CaptureMode.text}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CaptureSheet(initialMode: initialMode),
    );
  }

  @override
  ConsumerState<CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends ConsumerState<CaptureSheet> {
  late CaptureMode _selectedMode;
  CapturePreset _selectedPreset = CapturePreset.auto;
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _captionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  XFile? _pickedImage;
  bool _isUploading = false;
  bool _isAnalyzing = false;
  bool _isAnalyzingImage = false;
  bool _concise = false;

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.initialMode;
  }

  @override
  void dispose() {
    _textController.dispose();
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage({required ImageSource source}) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 70,
      );
      if (picked == null || !mounted) return;
      setState(() => _pickedImage = picked);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $source: $e')),
      );
    }
  }

  Future<void> _analyzeImage() async {
    final image = _pickedImage;
    if (image == null || _isAnalyzingImage) return;

    setState(() => _isAnalyzingImage = true);

    try {
      final bytes = await image.readAsBytes();
      final dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      final aiService = ref.read(aiServiceProvider);
      final result = await aiService.analyzeImage(
        dataUrl,
        preset: _selectedPreset,
      );

      if (!mounted) return;
      Navigator.pop(context); // Close the sheet
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AiResultScreen(result: result),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to analyze image: $e')),
      );
      setState(() => _isAnalyzingImage = false);
    }
  }

  Future<void> _saveImage() async {
    final userId = ref.read(authStateProvider).valueOrNull?.uid;
    final image = _pickedImage;
    if (userId == null || image == null || _isUploading) return;

    setState(() => _isUploading = true);

    try {
      final bytes = await image.readAsBytes();
      final filename = '${DateTime.now().millisecondsSinceEpoch}_${const Uuid().v4()}.jpg';
      final storage = ref.read(mediaStorageProvider);
      final url = await storage.uploadImage(userId, filename, bytes);

      final caption = _captionController.text.trim();
      final mindRepo = ref.read(mindRepositoryProvider);
      await mindRepo.createMemory(userId, {
        'title': caption.isNotEmpty ? caption : 'Captured image',
        'content': caption.isNotEmpty ? caption : 'Captured from ${image.name}',
        'category': 'note',
        'type': 'image',
        'image_url': url,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'tags': <String>[],
      });

      ref.invalidate(memoriesProvider);

      if (!mounted) return;
      const note = '[Image saved to your memories]';
      _textController.text = _textController.text.trim().isEmpty
          ? note
          : '${_textController.text.trim()} $note';
      setState(() {
        _pickedImage = null;
        _captionController.clear();
        _selectedMode = CaptureMode.text;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image saved to your memories')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save image: $e')),
      );
      setState(() => _isUploading = false);
    }
  }

  Future<void> _saveText() async {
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
      Navigator.pop(context); // Close the sheet
      
      // Navigate to the result screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AiResultScreen(result: result),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error analyzing text: $e')),
      );
      setState(() => _isAnalyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF12121A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Capture',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _ModeSelector(
                label: 'Text',
                isSelected: _selectedMode == CaptureMode.text,
                onTap: () => setState(() => _selectedMode = CaptureMode.text),
              ),
              const SizedBox(width: 8),
              _ModeSelector(
                label: 'Image',
                isSelected: _selectedMode == CaptureMode.image,
                onTap: () => setState(() => _selectedMode = CaptureMode.image),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Coming soon',
                child: _ModeSelector(
                  label: 'Voice',
                  isSelected: _selectedMode == CaptureMode.voice,
                  onTap: () {},
                  disabled: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_selectedMode == CaptureMode.text) ...[
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Save as:',
                style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CapturePreset.values.map((p) => _PresetChip(
                preset: p,
                isSelected: _selectedPreset == p,
                onTap: () => setState(() => _selectedPreset = p),
              )).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _textController,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'What\'s on your mind?',
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: const Color(0xFF0A0A0F),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.compress_outlined, size: 14, color: Colors.white38),
                const SizedBox(width: 6),
                const Text('Concise', style: TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(width: 4),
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
            ElevatedButton(
              onPressed: _isAnalyzing ? null : _saveText,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9D4EDD),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isAnalyzing 
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Analyze', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ] else if (_selectedMode == CaptureMode.image) ...[
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Save as:',
                style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CapturePreset.values.map((p) => _PresetChip(
                preset: p,
                isSelected: _selectedPreset == p,
                onTap: () => setState(() => _selectedPreset = p),
              )).toList(),
            ),
            const SizedBox(height: 12),
            if (_pickedImage == null) ...[
              Row(
                children: [
                  Expanded(
                    child: _ImageSourceTile(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      onTap: () => _pickImage(source: ImageSource.gallery),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ImageSourceTile(
                      icon: Icons.photo_camera_outlined,
                      label: 'Camera',
                      onTap: () => _pickImage(source: ImageSource.camera),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Pick an image to analyze it (extract tasks from screenshots/photos) or save it to your memories.',
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ] else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  File(_pickedImage!.path),
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => setState(() => _pickedImage = null),
                    icon: const Icon(Icons.refresh, size: 18, color: Colors.white70),
                    label: const Text('Choose again', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _pickImage(source: ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined, size: 18, color: Colors.white70),
                    label: const Text('Camera', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  ),
                ],
              ),
              TextField(
                controller: _captionController,
                maxLines: 2,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Add a note (optional)',
                  hintStyle: const TextStyle(color: Colors.white54),
                  filled: true,
                  fillColor: const Color(0xFF0A0A0F),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isUploading ? null : _saveImage,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        minimumSize: const Size(double.infinity, 52),
                        side: BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _isUploading
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70))
                          : const Text('Save only', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isAnalyzingImage ? null : _analyzeImage,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF9D4EDD),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _isAnalyzingImage
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Analyze', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ),
                ],
              ),
            ],
          ] else if (_selectedMode == CaptureMode.voice) ...[
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text(
                  'Voice capture coming soon',
                  style: TextStyle(color: Colors.white54),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool disabled;

  const _ModeSelector({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF9D4EDD) : const Color(0xFF0A0A0F),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected 
                ? Colors.white 
                : (disabled ? Colors.white38 : Colors.white70),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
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
          color: isSelected ? const Color(0xFF9D4EDD).withValues(alpha: 0.18) : const Color(0xFF0A0A0F),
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

class _ImageSourceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ImageSourceTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 96,
        decoration: BoxDecoration(
          color: const Color(0xFF0A0A0F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF9D4EDD), size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

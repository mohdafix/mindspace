import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'package:mindspace/core/assistant/assistant_input.dart';
import 'package:mindspace/core/assistant/assistant_provider.dart';

class AssistantInputSection extends ConsumerStatefulWidget {
  const AssistantInputSection({super.key});

  @override
  ConsumerState<AssistantInputSection> createState() => _AssistantInputSectionState();
}

class _AssistantInputSectionState extends ConsumerState<AssistantInputSection> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  
  final List<AssistantAttachment> _attachments = [];
  
  // Speech to text
  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (mounted) setState(() {});
    });
    _initSpeech();
  }

  void _initSpeech() async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      _speechEnabled = false;
      return;
    }
    
    _speechEnabled = await _speechToText.initialize(
      onError: (val) {
        // Silently ignore speech error
      },
      onStatus: (val) {
        if (val == 'done' || val == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );
    setState(() {});
  }

  void _startListening() async {
    await _speechToText.listen(onResult: (result) {
      setState(() {
        _controller.text = result.recognizedWords;
      });
    });
    setState(() => _isListening = true);
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() => _isListening = false);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty && _attachments.isEmpty) return;
    
    final input = AssistantInput(
      text: text,
      attachments: List.from(_attachments),
    );

    _controller.clear();
    _attachments.clear();
    _focusNode.unfocus();
    
    ref.read(assistantStateProvider.notifier).send(input);
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);
    if (pickedFile != null) {
      final file = File(pickedFile.path);
      final bytes = await file.readAsBytes();
      final base64Str = base64Encode(bytes);
      
      setState(() {
        _attachments.add(AssistantAttachment(
          file: file,
          type: AssistantAttachmentType.image,
          fileName: pickedFile.name,
          extractedContent: base64Str,
        ));
      });
    }
  }

  Future<void> _pickDocument() async {
    final result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null && result.path != null) {
      final file = File(result.path!);
      
      // Extract PDF text
      String? extractedText;
      try {
        final PdfDocument document = PdfDocument(inputBytes: await file.readAsBytes());
        final PdfTextExtractor extractor = PdfTextExtractor(document);
        extractedText = extractor.extractText();
        document.dispose();
      } catch (e) {
        // Silently ignore PDF extraction failure in production
      }

      setState(() {
        _attachments.add(AssistantAttachment(
          file: file,
          type: AssistantAttachmentType.pdf,
          fileName: result.name,
          extractedContent: extractedText,
        ));
      });
    }
  }

  void _removeAttachment(int index) {
    setState(() {
      _attachments.removeAt(index);
    });
  }

  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo),
                title: const Text('Photo Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.description),
                title: const Text('Document (PDF)'),
                onTap: () {
                  Navigator.pop(context);
                  _pickDocument();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAttachmentsArea() {
    if (_attachments.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 16, right: 16),
      child: SizedBox(
        height: 60,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _attachments.length,
          itemBuilder: (context, index) {
            final attachment = _attachments[index];
            final theme = Theme.of(context);
            
            Widget thumbnail;
            if (attachment.type == AssistantAttachmentType.image) {
              thumbnail = ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  attachment.file,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                ),
              );
            } else {
              thumbnail = Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.picture_as_pdf,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: Stack(
                children: [
                  thumbnail,
                  Positioned(
                    top: 2,
                    right: 2,
                    child: InkWell(
                      onTap: () => _removeAttachment(index),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close, size: 12, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final assistantState = ref.watch(assistantStateProvider);
    final theme = Theme.of(context);
    final isProcessing = assistantState.isProcessing;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildAttachmentsArea(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                icon: Icon(Icons.add_circle_outline, color: theme.colorScheme.primary),
                onPressed: _showAttachmentMenu,
                tooltip: 'Attach file',
              ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  maxLines: 4,
                  minLines: 1,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: _isListening ? 'Listening...' : 'Ask Mindspace anything...',
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  enabled: !isProcessing && !_isListening,
                  onSubmitted: (_) => _send(),
                ),
              ),
              if (_speechEnabled && _controller.text.isEmpty)
                IconButton(
                  icon: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    color: _isListening ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
                  ),
                  onPressed: _isListening ? _stopListening : _startListening,
                ),
              if (_controller.text.isNotEmpty || _attachments.isNotEmpty)
                IconButton(
                  icon: isProcessing
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.primary,
                          ),
                        )
                      : Icon(Icons.arrow_upward, color: theme.colorScheme.primary),
                  onPressed: isProcessing ? null : _send,
                  style: IconButton.styleFrom(
                    backgroundColor: isProcessing ? Colors.transparent : theme.colorScheme.primaryContainer,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

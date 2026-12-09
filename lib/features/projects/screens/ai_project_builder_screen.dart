import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/ai_session_model.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/projects/providers/project_provider.dart';

import 'dart:io' as io;
import 'package:file_picker/file_picker.dart' as file_picker;
import 'package:syncfusion_flutter_pdf/pdf.dart' as pdf;

enum BuilderStep { upload, extracting, interviewing, proposing, finished }

class AiProjectBuilderScreen extends ConsumerStatefulWidget {
  const AiProjectBuilderScreen({super.key});

  @override
  ConsumerState<AiProjectBuilderScreen> createState() =>
      _AiProjectBuilderScreenState();
}

class _AiProjectBuilderScreenState
    extends ConsumerState<AiProjectBuilderScreen> {
  BuilderStep _step = BuilderStep.upload;
  AiSession? _session;
  Map<String, dynamic>? _currentQuestion;
  final _answerCtrl = TextEditingController();
  final _scrollController = ScrollController();
  bool _isLoading = false;

  final String _dummyDocumentText = '''
Project Name: Mobile App Overhaul
Client: Acme Corp
Contract Value: 50000
Start Date: 2026-10-01
Scope Summary: A complete redesign of the mobile app to improve user engagement.
''';

  @override
  void dispose() {
    _answerCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickAndExtractDocument() async {
    final result = await file_picker.FilePicker.pickFile(
      type: file_picker.FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null && result.path != null) {
      final file = io.File(result.path!);
      
      setState(() {
        _step = BuilderStep.extracting;
        _isLoading = true;
      });

      String? extractedText;
      try {
        final pdf.PdfDocument document = pdf.PdfDocument(inputBytes: await file.readAsBytes());
        final pdf.PdfTextExtractor extractor = pdf.PdfTextExtractor(document);
        extractedText = extractor.extractText();
        document.dispose();
      } catch (e) {
        extractedText = _dummyDocumentText;
      }

      await _startExtraction(extractedText ?? _dummyDocumentText);
    }
  }

  Future<void> _startExtraction(String documentText) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;

    setState(() {
      _step = BuilderStep.extracting;
      _isLoading = true;
    });

    try {
      final service = ref.read(aiProjectBuilderServiceProvider);
      // Using a dummy project ID since the project isn't created until the end.
      final newSession = await service.extractDocument(
        userId: userId,
        projectId: 'temp_project_id',
        documentText: documentText,
        documentType: 'text',
      );

      setState(() {
        _session = newSession;
      });
      await _loadNextQuestion();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() {
          _step = BuilderStep.upload;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadNextQuestion() async {
    final service = ref.read(aiProjectBuilderServiceProvider);
    try {
      final question = await service.getNextQuestion(_session!);
      if (question == null) {
        await _generateProposal();
      } else {
        setState(() {
          _currentQuestion = question;
          _step = BuilderStep.interviewing;
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _submitAnswer() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null || _session == null || _currentQuestion == null) return;

    final answer = _answerCtrl.text.trim();
    if (answer.isEmpty) return;

    setState(() {
      _isLoading = true;
    });

    final service = ref.read(aiProjectBuilderServiceProvider);

    try {
      final updatedSession = await service.submitAnswer(
        userId: userId,
        projectId: 'temp_project_id', // Note: using temp id here, consistent with creation
        session: _session!,
        question: _currentQuestion!['question'],
        questionType: _currentQuestion!['topic'],
        answer: answer,
      );

      setState(() {
        _session = updatedSession;
        _answerCtrl.clear();
      });

      await _loadNextQuestion();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _generateProposal() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null || _session == null) return;

    setState(() {
      _step = BuilderStep.proposing;
      _isLoading = true;
    });

    final service = ref.read(aiProjectBuilderServiceProvider);
    try {
      final updatedSession = await service.generateProposal(
        userId: userId,
        projectId: 'temp_project_id',
        session: _session!,
      );

      setState(() {
        _session = updatedSession;
      });

      await _buildProject();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _buildProject() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null || _session == null) return;

    final service = ref.read(aiProjectBuilderServiceProvider);
    try {
      await service.buildProject(
        userId: userId,
        session: _session!,
      );

      ref.invalidate(projectsProvider);

      setState(() {
        _step = BuilderStep.finished;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildUploadStep() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.upload_file, size: 80, color: AppColors.primaryPurple),
          const SizedBox(height: 24),
          const Text(
            'Upload Project Document',
            style: TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text(
            'Upload a brief, PO, or contract to let AI extract project details.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.darkTextSecondary, fontSize: 14),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: _pickAndExtractDocument,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Upload Document',
                style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryPurple,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingStep(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.primaryPurple),
          const SizedBox(height: 24),
          Text(
            message,
            style: const TextStyle(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildFinishedStep() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, size: 80, color: Colors.green),
          const SizedBox(height: 24),
          const Text(
            'Project Built Successfully!',
            style: TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryPurple,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ),
            child: const Text('View Project',
                style: TextStyle(color: Colors.white, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _buildInterviewingStep() {
    final log = _session?.interviewLog ?? [];
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: log.length + (_currentQuestion != null ? 1 : 0),
            itemBuilder: (context, index) {
              if (index < log.length) {
                final entry = log[index];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ChatBubble(
                        text: entry.question, isUser: false, isAiVoice: true),
                    if (entry.answer != null && entry.answer!.isNotEmpty)
                      _ChatBubble(text: entry.answer!, isUser: true),
                  ],
                );
              } else {
                final q = _currentQuestion!['question'] as String;
                return _ChatBubble(text: q, isUser: false, isAiVoice: true);
              }
            },
          ),
        ),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: CircularProgressIndicator(color: AppColors.primaryPurple),
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppColors.darkSurfaceLight,
              border: Border(
                  top: BorderSide(color: AppColors.darkSurface)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _answerCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Type your answer...',
                      hintStyle:
                          const TextStyle(color: AppColors.darkTextSecondary),
                      filled: true,
                      fillColor: AppColors.darkSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                    onSubmitted: (_) => _submitAnswer(),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: _submitAnswer,
                  icon: const Icon(Icons.send, color: AppColors.primaryPurple),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.darkSurface,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('AI Project Builder',
            style: TextStyle(color: Colors.white)),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_step) {
      case BuilderStep.upload:
        return _buildUploadStep();
      case BuilderStep.extracting:
        return _buildLoadingStep('Extracting details from document...');
      case BuilderStep.interviewing:
        return _buildInterviewingStep();
      case BuilderStep.proposing:
        return _buildLoadingStep('Generating project proposal...');
      case BuilderStep.finished:
        return _buildFinishedStep();
    }
  }
}

class _ChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final bool isAiVoice;

  const _ChatBubble({
    required this.text,
    required this.isUser,
    this.isAiVoice = false,
  });

  @override
  Widget build(BuildContext context) {
    final alignment =
        isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bgColor = isUser
        ? AppColors.primaryPurple
        : AppColors.darkSurfaceLight;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          if (!isUser && isAiVoice)
            const Padding(
              padding: EdgeInsets.only(left: 12, bottom: 4),
              child: Text(
                'AI Assistant',
                style: TextStyle(color: AppColors.darkTextSecondary, fontSize: 12),
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16).copyWith(
                bottomRight: isUser ? Radius.zero : const Radius.circular(16),
                bottomLeft: !isUser ? Radius.zero : const Radius.circular(16),
              ),
            ),
            child: Text(
              text,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

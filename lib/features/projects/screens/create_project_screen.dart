import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/project_model.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/projects/providers/project_provider.dart';
import 'package:mindspace/features/projects/screens/ai_project_builder_screen.dart';
import 'package:go_router/go_router.dart';

/// Full-page screen for creating a new project.
/// Offers two paths: Manual creation or AI Builder (Phase 4).
class CreateProjectScreen extends ConsumerStatefulWidget {
  const CreateProjectScreen({super.key});

  @override
  ConsumerState<CreateProjectScreen> createState() =>
      _CreateProjectScreenState();
}

class _CreateProjectScreenState extends ConsumerState<CreateProjectScreen> {
  final _nameCtrl = TextEditingController();
  final _clientCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  ProjectStatus _status = ProjectStatus.active;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _clientCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _createManually() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Project name is required')),
      );
      return;
    }
    setState(() => _saving = true);

    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      setState(() => _saving = false);
      return;
    }

    final repo = ref.read(projectRepositoryProvider);
    final flowRepo = ref.read(projectFlowRepositoryProvider);

    final project = await repo.createProject(
      userId,
      name,
      description:
          _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      client: _clientCtrl.text.trim().isEmpty ? null : _clientCtrl.text.trim(),
      status: _status,
    );

    await flowRepo.createDefaultFlow(userId, project.id);

    ref.invalidate(projectsProvider);

    if (mounted) Navigator.pop(context);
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
        title: const Text('New Project',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // AI Builder card
            _AiBuilderCard(
              onTap: () {
                context.push('/projects/ai-builder');
              },
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                    child: Divider(color: AppColors.darkSurfaceLight)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: const Text('or create manually',
                      style: TextStyle(
                          color: AppColors.darkTextSecondary, fontSize: 12)),
                ),
                const Expanded(
                    child: Divider(color: AppColors.darkSurfaceLight)),
              ],
            ),
            const SizedBox(height: 24),
            // Name
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Project Name *',
                labelStyle: TextStyle(color: AppColors.darkTextSecondary),
                enabledBorder: UnderlineInputBorder(
                    borderSide:
                        BorderSide(color: AppColors.darkSurfaceLight)),
                focusedBorder: UnderlineInputBorder(
                    borderSide:
                        BorderSide(color: AppColors.primaryPurple)),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            // Client
            TextField(
              controller: _clientCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Client (optional)',
                labelStyle: TextStyle(color: AppColors.darkTextSecondary),
                enabledBorder: UnderlineInputBorder(
                    borderSide:
                        BorderSide(color: AppColors.darkSurfaceLight)),
                focusedBorder: UnderlineInputBorder(
                    borderSide:
                        BorderSide(color: AppColors.primaryPurple)),
              ),
            ),
            const SizedBox(height: 16),
            // Description
            TextField(
              controller: _descCtrl,
              style: const TextStyle(color: Colors.white),
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                labelStyle: TextStyle(color: AppColors.darkTextSecondary),
                enabledBorder: OutlineInputBorder(
                    borderSide:
                        BorderSide(color: AppColors.darkSurfaceLight)),
                focusedBorder: OutlineInputBorder(
                    borderSide:
                        BorderSide(color: AppColors.primaryPurple)),
              ),
            ),
            const SizedBox(height: 24),
            // Status
            Text('Status',
                style: theme.textTheme.labelLarge
                    ?.copyWith(color: AppColors.darkTextSecondary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ProjectStatus.active,
                ProjectStatus.onTrack,
                ProjectStatus.atRisk,
                ProjectStatus.onHold,
              ].map((s) {
                final selected = _status == s;
                return ChoiceChip(
                  label: Text(s.displayName),
                  selected: selected,
                  onSelected: (_) => setState(() => _status = s),
                  selectedColor: s.color,
                  backgroundColor: AppColors.darkSurfaceLight,
                  labelStyle: TextStyle(
                    color: selected
                        ? Colors.white
                        : AppColors.darkTextSecondary,
                    fontSize: 12,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _createManually,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _saving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Create Project',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiBuilderCard extends StatelessWidget {
  final VoidCallback onTap;
  const _AiBuilderCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primaryPurple.withValues(alpha: 0.3),
              Colors.blue.withValues(alpha: 0.15),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primaryPurple.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome,
                  color: AppColors.primaryPurple, size: 24),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Build with AI',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15)),
                  SizedBox(height: 4),
                  Text(
                    'Upload a document and let AI design your project structure.',
                    style: TextStyle(
                        color: AppColors.darkTextSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                size: 14, color: AppColors.darkTextSecondary),
          ],
        ),
      ),
    );
  }
}

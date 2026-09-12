import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/features/mind/providers/mind_provider.dart';
import 'package:mindspace/features/mind/screens/memory_list_screen.dart';
import 'package:mindspace/features/mind/widgets/mind_category_card.dart';

class MindScreen extends ConsumerWidget {
  const MindScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memories = ref.watch(memoriesProvider).valueOrNull ?? [];

    int count(String category) =>
        memories.where((m) => (m['category'] ?? 'note') == category).length;

    void openCategory(String? category, String title) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MemoryListScreen(category: category, title: title),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mind Base',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Your remembered information',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.count(
                padding: const EdgeInsets.only(left: 16, right: 16, bottom: 100),
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  MindCategoryCard(
                    title: 'Projects',
                    icon: Icons.folder,
                    color: const Color(0xFF9D4EDD),
                    count: count('project'),
                    onTap: () => openCategory('project', 'Projects'),
                  ),
                  MindCategoryCard(
                    title: 'People',
                    icon: Icons.person,
                    color: Colors.blue,
                    count: count('person'),
                    onTap: () => openCategory('person', 'People'),
                  ),
                  MindCategoryCard(
                    title: 'Companies',
                    icon: Icons.business,
                    color: Colors.teal,
                    count: count('company'),
                    onTap: () => openCategory('company', 'Companies'),
                  ),
                  MindCategoryCard(
                    title: 'Information',
                    icon: Icons.lightbulb,
                    color: Colors.amber,
                    count: count('information'),
                    onTap: () => openCategory('information', 'Information'),
                  ),
                  MindCategoryCard(
                    title: 'All Memories',
                    icon: Icons.all_inbox,
                    color: Colors.orange,
                    count: memories.length,
                    onTap: () => openCategory(null, 'All Memories'),
                  ),
                  MindCategoryCard(
                    title: 'Documents',
                    icon: Icons.description,
                    color: Colors.green,
                    count: count('document'),
                    onTap: () => openCategory('document', 'Documents'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

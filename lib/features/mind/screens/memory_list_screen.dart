import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/widgets/empty_state.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/mind/providers/mind_provider.dart';

class MemoryListScreen extends ConsumerStatefulWidget {
  final String? category;
  final String title;

  const MemoryListScreen({super.key, this.category, this.title = 'All Memories'});

  @override
  ConsumerState<MemoryListScreen> createState() => _MemoryListScreenState();
}

class _MemoryListScreenState extends ConsumerState<MemoryListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  final Set<String> _hiddenMemoryIds = {};

  Future<bool> _deleteMemory(String memoryId) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return false;
    final repo = ref.read(mindRepositoryProvider);
    try {
      await repo.deleteMemory(userId, memoryId);
      setState(() {
        _hiddenMemoryIds.add(memoryId);
      });
      ref.invalidate(memoriesProvider);
      return true;
    } catch (e) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete: $e')),
      );
      return false;
    }
  }

  bool _matches(Map<String, dynamic> memory) {
    if (_searchQuery.isEmpty) return true;
    final haystack = [
      memory['title'] ?? '',
      memory['content'] ?? '',
    ].join(' ').toLowerCase();
    return haystack.contains(_searchQuery);
  }

  @override
  Widget build(BuildContext context) {
    final memoriesAsync = ref.watch(memoriesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: memoriesAsync.when(
        data: (allMemories) {
          final memories = (widget.category == null
                  ? allMemories
                  : allMemories
                      .where((m) => (m['category'] ?? 'note') == widget.category)
                      .toList())
              .where(_matches)
              .where((m) => !_hiddenMemoryIds.contains(m['id']))
              .toList();
          if (allMemories.isEmpty) {
            return const EmptyState(
              icon: Icons.memory_outlined,
              title: 'No memories yet',
              subtitle: 'Capture something or let the AI save facts for you.',
            );
          }
          if (memories.isEmpty) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'No matches',
              subtitle: 'Try a different search.',
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) =>
                      setState(() => _searchQuery = value.trim().toLowerCase()),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search memories...',
                    hintStyle: const TextStyle(color: Colors.white38),
                    prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 20),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear, color: Colors.white38, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          ),
                    filled: true,
                    fillColor: const Color(0xFF12121A),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: memories.length,
                  itemBuilder: (context, index) {
                    final memory = memories[index];
                    return Dismissible(
                      key: ValueKey(memory['id']),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) {},
                      confirmDismiss: (_) async {
                        return await _deleteMemory(memory['id'] as String);
                      },
                      background: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.centerRight,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.delete_outline, color: Colors.white),
                            SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      child: _MemoryCard(memory: memory),
                    );
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF9D4EDD))),
        error: (err, stack) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.red))),
      ),
    );
  }
}

class _MemoryCard extends StatelessWidget {
  final Map<String, dynamic> memory;

  const _MemoryCard({required this.memory});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF1A1A24),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    memory['title'] ?? 'Untitled',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF9D4EDD).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    (memory['category'] ?? 'note').toString().toUpperCase(),
                    style: const TextStyle(fontSize: 10, color: Color(0xFF9D4EDD), fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (memory['type'] == 'image' && memory['image_url'] != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  memory['image_url'] as String,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              memory['content'] ?? '',
              style: const TextStyle(color: Colors.white70, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
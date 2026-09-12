import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindspace/features/home/models/home_section.dart';
import 'package:mindspace/features/home/providers/home_layout_provider.dart';

class HomeCustomizeScreen extends ConsumerStatefulWidget {
  const HomeCustomizeScreen({super.key});

  @override
  ConsumerState<HomeCustomizeScreen> createState() => _HomeCustomizeScreenState();
}

class _HomeCustomizeScreenState extends ConsumerState<HomeCustomizeScreen> {
  late List<HomeSection> _order;

  @override
  void initState() {
    super.initState();
    _order = _load();
  }

  List<HomeSection> _load() {
    final saved = ref.read(homeSectionOrderProvider).valueOrNull;
    if (saved != null) return List.of(saved);
    return List.of(HomeSection.defaultOrder);
  }

  bool get _isDefault => _sameOrder(_order, HomeSection.defaultOrder);

  static bool _sameOrder(List<HomeSection> a, List<HomeSection> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> _save() async {
    await ref.read(homeLayoutControllerProvider).saveOrder(_order);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Home layout saved')),
      );
      context.pop();
    }
  }

  Future<void> _reset() async {
    setState(() {
      _order = List.of(HomeSection.defaultOrder);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        title: const Text('Customize Home'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              'Drag the handle to rearrange home sections. Changes save to your account.',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),
          Expanded(
            child: ReorderableListView(
              buildDefaultDragHandles: false,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              onReorder: (oldIndex, newIndex) {
                setState(() {
                  if (newIndex > oldIndex) newIndex -= 1;
                  final section = _order.removeAt(oldIndex);
                  _order.insert(newIndex, section);
                });
              },
              children: [
                for (int i = 0; i < _order.length; i++)
                  Padding(
                    key: ValueKey(_order[i].name),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF12121A),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                        leading: Icon(_order[i].icon, color: const Color(0xFF9D4EDD)),
                        title: Text(
                          _order[i].label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: ReorderableDragStartListener(
                          index: i,
                          child: const Icon(Icons.drag_handle, color: Colors.white38),
                        ),
                        onTap: () {},
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: _isDefault ? null : _reset,
                    child: const Text('Reset to default'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF9D4EDD),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Save', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
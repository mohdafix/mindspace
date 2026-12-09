import 'package:flutter/material.dart';
import 'package:mindspace/core/models/memory_model.dart';
import 'package:mindspace/core/widgets/app_card.dart';

class MemoryCard extends StatelessWidget {
  final Memory memory;
  final VoidCallback? onTap;

  const MemoryCard({
    super.key,
    required this.memory,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoryData = _getCategoryData(memory.category, theme);

    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: categoryData.color.withValues(alpha: 0.15),
            ),
            child: Icon(
              categoryData.icon,
              color: categoryData.color,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  memory.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (memory.content != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    memory.content!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (memory.tags.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: memory.tags.map((tag) {
                      return Text(
                        '#$tag',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  _CategoryData _getCategoryData(MemoryCategory category, ThemeData theme) {
    switch (category) {
      case MemoryCategory.project:
        return _CategoryData(Icons.folder, Colors.blue);
      case MemoryCategory.person:
        return _CategoryData(Icons.person, Colors.green);
      case MemoryCategory.company:
        return _CategoryData(Icons.business, Colors.purple);
      case MemoryCategory.information:
        return _CategoryData(Icons.info, Colors.lightBlue);
      case MemoryCategory.preference:
        return _CategoryData(Icons.settings, Colors.orange);
      case MemoryCategory.note:
        return _CategoryData(Icons.note, Colors.yellow);
      case MemoryCategory.document:
        return _CategoryData(Icons.description, Colors.teal);
    }
  }
}

class _CategoryData {
  final IconData icon;
  final Color color;

  _CategoryData(this.icon, this.color);
}

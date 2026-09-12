import 'package:flutter/material.dart';

class TaskFilterChips extends StatelessWidget {
  final String selected;
  final Function(String) onSelected;

  const TaskFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final filters = [
      {'id': 'all', 'label': 'All'},
      {'id': 'today', 'label': 'Today'},
      {'id': 'upcoming', 'label': 'Upcoming'},
      {'id': 'inbox', 'label': 'Inbox'},
      {'id': 'bills', 'label': 'Bills'},
      {'id': 'completed', 'label': 'Completed'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: filters.map((filter) {
          final isSelected = selected == filter['id'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              label: Text(
                filter['label']!,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white70,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              backgroundColor: isSelected 
                  ? const Color(0xFF9D4EDD) 
                  : const Color(0xFF12121A),
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              onPressed: () => onSelected(filter['id']!),
            ),
          );
        }).toList(),
      ),
    );
  }
}

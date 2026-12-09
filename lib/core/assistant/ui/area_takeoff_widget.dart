import 'package:flutter/material.dart';
import 'package:mindspace/core/assistant/workspace.dart';

class AreaTakeoffWidget extends StatelessWidget {
  final AreaTakeoffComponent component;

  const AreaTakeoffWidget({super.key, required this.component});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (component.title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                component.title,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
          
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStatePropertyAll(
                theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
              ),
              columnSpacing: 24,
              columns: const [
                DataColumn(label: Text('Description', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Dimensions', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Area (m²)', style: TextStyle(fontWeight: FontWeight.bold)), numeric: true),
              ],
              rows: [
                ...component.items.map((item) {
                  return DataRow(
                    cells: [
                      DataCell(Text(item.description, style: theme.textTheme.bodyMedium)),
                      DataCell(Text(item.dimensions, style: theme.textTheme.bodyMedium)),
                      DataCell(Text(item.areaSqM.toStringAsFixed(2), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500))),
                    ],
                  );
                }),
                // Total Row
                DataRow(
                  color: WidgetStatePropertyAll(theme.colorScheme.primaryContainer.withValues(alpha: 0.2)),
                  cells: [
                    DataCell(Text('TOTAL', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary))),
                    const DataCell(Text('')),
                    DataCell(Text(
                      component.totalAreaSqM.toStringAsFixed(2),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    )),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/assistant/workspace.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/core/assistant/ui/action_dispatcher.dart';
import 'package:mindspace/core/widgets/task_card.dart';
import 'package:mindspace/features/tasks/screens/edit_task_sheet.dart';
import 'package:mindspace/features/lists/widgets/list_widget.dart';
import 'package:mindspace/core/assistant/ui/task_collection_widget.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:mindspace/core/assistant/ui/interactive_calculator_widget.dart';
import 'package:mindspace/core/assistant/ui/area_takeoff_widget.dart';

/// Renders a [WorkspaceComponent] into a Flutter Widget.
class ComponentRegistry {
  static Widget build(BuildContext context, WidgetRef ref, WorkspaceComponent component) {
    if (component is TextComponent) {
      return _buildText(context, component);
    } else if (component is TaskRefComponent) {
      return _buildTaskRef(context, ref, component);
    } else if (component is ChecklistComponent) {
      return _buildChecklist(context, ref, component);
    } else if (component is MetricComponent) {
      return _buildMetric(context, component);
    } else if (component is TaskCollectionComponent) {
      return _buildTaskCollection(context, ref, component);
    } else if (component is ListRefComponent) {
      return ListWidget(listId: component.listId);
    } else if (component is DividerComponent) {
      return const Divider(height: 32);
    } else if (component is ChartComponent) {
      return _buildChart(context, component);
    } else if (component is InteractiveCalculatorComponent) {
      return _buildCalculator(context, component);
    } else if (component is AreaTakeoffComponent) {
      return AreaTakeoffWidget(component: component);
    }
    
    // Fallback for unsupported components
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(
        'Unsupported component: ${component.runtimeType}',
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }

  static Widget _buildText(BuildContext context, TextComponent component) {
    final theme = Theme.of(context);
    TextStyle? style;
    
    switch (component.style) {
      case TextComponentStyle.heading:
        style = theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold);
        break;
      case TextComponentStyle.subheading:
        style = theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600);
        break;
      case TextComponentStyle.caption:
        style = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
        break;
      case TextComponentStyle.emphasis:
        style = theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w500,
        );
        break;
      case TextComponentStyle.body:
        style = theme.textTheme.bodyMedium;
        break;
    }
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Text(component.text, style: style),
    );
  }

  static Widget _buildTaskRef(BuildContext context, WidgetRef ref, TaskRefComponent component) {
    final taskAsync = ref.watch(taskByIdProvider(component.taskId));
    
    return taskAsync.when(
      data: (task) {
        if (task == null) return const SizedBox.shrink();
        
        return TaskCard(
          task: task,
          isActionable: true,
          onComplete: () {
            ref.read(actionDispatcherProvider).dispatch(
              CompleteTaskAction(task.id, isCompleted: task.status != TaskStatus.completed)
            );
          },
          onEdit: () {
            EditTaskSheet.show(context, task);
          },
          onDelete: () {
             ref.read(actionDispatcherProvider).dispatch(
              DeleteTaskAction(task.id)
            );
          },
          onDefer: () {
             ref.read(actionDispatcherProvider).dispatch(
              DeferTaskAction(task.id, DateTime.now().add(const Duration(days: 1)))
            );
          },
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.all(16.0),
        child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  static Widget _buildChecklist(BuildContext context, WidgetRef ref, ChecklistComponent component) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: component.items.map((item) => _ChecklistItemWidget(item: item)).toList(),
    );
  }

  static Widget _buildMetric(BuildContext context, MetricComponent component) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (component.icon != null)
             // Simple fallback for icon parsing. Real app might use a registry.
             Icon(Icons.bar_chart, color: theme.colorScheme.primary, size: 24),
          const SizedBox(height: 8),
          Text(
            component.value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          Text(
            component.label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildTaskCollection(BuildContext context, WidgetRef ref, TaskCollectionComponent component) {
    return TaskCollectionWidget(component: component);
  }

  static Widget _buildChart(BuildContext context, ChartComponent component) {
    final theme = Theme.of(context);
    
    // Find min/max for y-axis
    double minY = double.infinity;
    double maxY = double.negativeInfinity;
    for (var series in component.series) {
      for (var p in series.dataPoints) {
        if (p < minY) minY = p.toDouble();
        if (p > maxY) maxY = p.toDouble();
      }
    }
    if (minY == double.infinity) minY = 0;
    if (maxY == double.negativeInfinity) maxY = 100;
    
    // Add some padding to maxY
    maxY = maxY + (maxY - minY) * 0.1;
    if (minY > 0) minY = 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (component.title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: Text(
              component.title,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
        SizedBox(
          height: 250,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(show: true, drawVerticalLine: false),
              titlesData: FlTitlesData(
                show: true,
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= component.xAxisLabels.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          component.xAxisLabels[index],
                          style: theme.textTheme.bodySmall,
                        ),
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        value.toInt().toString(),
                        style: theme.textTheme.bodySmall,
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              minX: 0,
              maxX: (component.xAxisLabels.length - 1).toDouble(),
              minY: minY,
              maxY: maxY,
              lineBarsData: component.series.map((s) {
                return LineChartBarData(
                  spots: List.generate(
                    s.dataPoints.length,
                    (index) => FlSpot(index.toDouble(), s.dataPoints[index].toDouble()),
                  ),
                  isCurved: true,
                  color: Color(int.parse(s.colorHex.replaceAll('#', '0xFF'))),
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(show: false),
                  belowBarData: BarAreaData(show: false),
                );
              }).toList(),
            ),
          ),
        ),
        // Legend
        Padding(
          padding: const EdgeInsets.only(top: 16.0),
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: component.series.map((s) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Color(int.parse(s.colorHex.replaceAll('#', '0xFF'))),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(s.name, style: theme.textTheme.bodySmall),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  static Widget _buildCalculator(BuildContext context, InteractiveCalculatorComponent component) {
    return InteractiveCalculatorWidget(component: component);
  }
}

class _ChecklistItemWidget extends ConsumerWidget {
  final ChecklistItem item;
  
  const _ChecklistItemWidget({required this.item});
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (item.taskId != null) {
       final taskAsync = ref.watch(taskByIdProvider(item.taskId!));
       final task = taskAsync.valueOrNull;
       final isCompleted = task?.status == TaskStatus.completed || item.checked;
       
       return CheckboxListTile(
         title: Text(
           task?.title ?? item.label,
           style: TextStyle(
             decoration: isCompleted ? TextDecoration.lineThrough : null,
           ),
         ),
         value: isCompleted,
         onChanged: task == null ? null : (checked) async {
           if (checked == true) {
             ref.read(actionDispatcherProvider).dispatch(CompleteTaskAction(task.id));
           }
         },
         controlAffinity: ListTileControlAffinity.leading,
         contentPadding: EdgeInsets.zero,
         visualDensity: VisualDensity.compact,
       );
    }
    
    return CheckboxListTile(
      title: Text(
        item.label,
        style: TextStyle(decoration: item.checked ? TextDecoration.lineThrough : null),
      ),
      value: item.checked,
      onChanged: null,
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
    );
  }
}


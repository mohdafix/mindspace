import 'package:mindspace/core/assistant/context_engine.dart';
import 'package:mindspace/core/assistant/intent.dart';
import 'package:mindspace/core/assistant/orchestrator.dart';
import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/assistant/workspace.dart';
import 'package:mindspace/core/models/task_model.dart';

/// Central domain service that translates raw context and tool results
/// into a structured [Workspace] presentation layer.
class WorkspaceComposer {
  Workspace? compose(AssistantResponse response, AssistantContext context) {
    final successes = response.toolResults.whereType<ToolSuccess>().toList();
    
    // Extract specific results
    final dailyOverviewResult = successes.where((r) => r.entityType == 'workspace_daily').firstOrNull;
    final pipelineResult = successes.where((r) => r.entityType == 'workspace_pipeline').firstOrNull;
    final waitingOnResult = successes.where((r) => r.entityType == 'workspace_waiting_on').firstOrNull;
    final scheduleResult = successes.where((r) => r.entityType == 'workspace_schedule').firstOrNull;
    final taskListResult = successes.where((r) => r.entityType == 'task_list').firstOrNull;

    final listResult = successes.where((r) => r.entityType == 'list').firstOrNull;

    // Count how many semantic domains were returned (excluding basic task lists and daily overview)
    int domainCount = 0;
    if (pipelineResult != null) domainCount++;
    if (waitingOnResult != null) domainCount++;
    if (scheduleResult != null) domainCount++;

    // If there are multiple domains returned, compose a Planning Workspace
    if (domainCount > 1 || (domainCount == 1 && taskListResult != null)) {
      return _composePlanning(
        pipelineResult: pipelineResult,
        waitingOnResult: waitingOnResult,
        scheduleResult: scheduleResult,
        taskListResult: taskListResult,
        context: context,
      );
    }

    // Otherwise, handle single domains normally
    if (dailyOverviewResult != null || response.intent is DailyOverviewIntent) {
      return _composeDailyOverview(context);
    }
    if (listResult != null) {
      return _composeList(listResult, context);
    }
    
    final taskResult = successes.where((r) => r.entityType == 'task').firstOrNull;
    if (taskResult != null) {
      return Workspace(
        workspaceType: 'task_detail',
        title: taskResult.message,
        sections: [
          WorkspaceSection(
            id: 'task_content',
            components: [TaskRefComponent(taskId: taskResult.entityId!)],
          ),
        ],
      );
    }
    
    final projectionResult = successes.where((r) => r.entityType == 'financial_projection').firstOrNull;
    if (projectionResult != null) {
      return _composeFinancialProjection(projectionResult, context);
    }
    
    final takeoffResult = successes.where((r) => r.entityType == 'area_takeoff').firstOrNull;
    if (takeoffResult != null) {
      return _composeAreaTakeoff(takeoffResult, context);
    }

    if (pipelineResult != null) {
      return _composePipeline(pipelineResult, context);
    }
    if (waitingOnResult != null) {
      return _composeWaitingOn(waitingOnResult, context);
    }
    if (scheduleResult != null) {
      return _composeSchedule(scheduleResult, context);
    }
    if (taskListResult != null) {
      return _composeTaskList(taskListResult, context);
    }

    return null;
  }

  Workspace _composeList(ToolSuccess result, AssistantContext context) {
    return Workspace(
      workspaceType: 'list',
      title: result.data?['title'] as String?,
      sections: [
        WorkspaceSection(
          id: 'list_content',
          components: [ListRefComponent(listId: result.entityId!)],
        ),
      ],
    );
  }

  Workspace _composeFinancialProjection(ToolSuccess result, AssistantContext context) {
    final data = result.data!;
    
    // Convert to double carefully since JSON decoding might yield ints or doubles
    List<num> balanceData = (data['balance'] as List).cast<num>();
    List<num> principalData = (data['principal'] as List).cast<num>();
    List<num> interestData = (data['interest'] as List).cast<num>();
    
    final series1 = ChartSeries(name: 'Remaining Balance', dataPoints: balanceData, colorHex: '#7C3AED');
    final series2 = ChartSeries(name: 'Principal Paid', dataPoints: principalData, colorHex: '#10B981');
    final series3 = ChartSeries(name: 'Interest Paid', dataPoints: interestData, colorHex: '#F59E0B');
    
    return Workspace(
      workspaceType: 'financial_projection',
      title: data['title'] as String?,
      sections: [
        WorkspaceSection(
          id: 'chart',
          components: [
            ChartComponent(
              title: '',
              type: 'line',
              xAxisLabels: (data['labels'] as List).cast<String>(),
              series: [series1, series2, series3],
            ),
          ],
        ),
        WorkspaceSection(
          id: 'calculator',
          components: [
            InteractiveCalculatorComponent(
              title: 'Adjust Parameters',
              calculatorType: 'loan_calculator',
              initialParams: {
                'principal': data['loanAmount'],
                'rate': data['interestRate'],
                'term': data['years'],
              },
            ),
          ],
        ),
      ],
    );
  }

  Workspace _composeAreaTakeoff(ToolSuccess result, AssistantContext context) {
    final data = result.data!;
    
    final itemsList = (data['items'] as List).map((item) {
      final i = item as Map<String, dynamic>;
      return AreaTakeoffItem(
        description: i['description'] as String,
        dimensions: i['dimensions'] as String,
        areaSqM: (i['areaSqM'] as num).toDouble(),
      );
    }).toList();

    return Workspace(
      workspaceType: 'area_takeoff',
      title: data['title'] as String?,
      sections: [
        WorkspaceSection(
          id: 'takeoff',
          components: [
            AreaTakeoffComponent(
              title: '',
              items: itemsList,
              totalAreaSqM: (data['totalAreaSqM'] as num).toDouble(),
            ),
          ],
        ),
      ],
    );
  }

  /// Composes the Daily Overview Workspace based purely on domain state.
  Workspace _composeDailyOverview(AssistantContext context) {
    final sections = <WorkspaceSection>[];

    // 1. Overdue Section
    if (context.overdueTasks.isNotEmpty) {
      sections.add(WorkspaceSection(
        id: 'overdue',
        title: 'OVERDUE',
        components: [
          ChecklistComponent(
            items: context.overdueTasks
                .map((t) => ChecklistItem(
                      label: t.title,
                      taskId: t.id,
                      checked: t.status == TaskStatus.completed,
                    ))
                .toList(),
          ),
        ],
      ));
    }

    // 2. Today Section
    if (context.todayTasks.isNotEmpty) {
      sections.add(WorkspaceSection(
        id: 'today',
        title: 'TODAY',
        components: [
          ChecklistComponent(
            items: context.todayTasks
                .map((t) => ChecklistItem(
                      label: t.title,
                      taskId: t.id,
                      checked: t.status == TaskStatus.completed,
                    ))
                .toList(),
          ),
        ],
      ));
    } else {
      sections.add(const WorkspaceSection(
        id: 'today_empty',
        title: 'TODAY',
        components: [
          TextComponent(
            text: 'You have no tasks scheduled for today. Take a breather!',
            style: TextComponentStyle.caption,
          ),
        ],
      ));
    }

    // 3. Waiting On Section
    if (context.waitingTasks.isNotEmpty) {
      sections.add(WorkspaceSection(
        id: 'waiting_on',
        title: 'WAITING ON',
        components: context.waitingTasks
            .map((t) => TaskRefComponent(taskId: t.id))
            .toList(),
      ));
    }

    return Workspace(
      workspaceType: 'daily_overview',
      title: 'Daily Overview',
      sections: sections,
    );
  }

  /// Composes a custom workspace based on a list of tasks (e.g. filtered).
  Workspace _composeTaskList(ToolSuccess searchResult, AssistantContext context) {
    final tasksData = searchResult.data?['tasks'] as List<dynamic>? ?? [];
    
    final components = <WorkspaceComponent>[];
    if (tasksData.isEmpty) {
      components.add(const TextComponent(
        text: 'No items match your request.',
        style: TextComponentStyle.caption,
      ));
    } else {
      final layout = searchResult.data?['layout'] as String? ?? 'list';
      final taskIds = tasksData.map((t) => (t as Map<String, dynamic>)['id'] as String).toList();
      components.add(TaskCollectionComponent(
        taskIds: taskIds,
        layout: layout,
      ));
    }

    return Workspace(
      workspaceType: 'task_list',
      title: searchResult.message,
      sections: [
        WorkspaceSection(
          id: 'results',
          components: components,
        ),
      ],
    );
  }

  Workspace _composePipeline(ToolSuccess result, AssistantContext context) {
    final itemsData = result.data?['items'] as List<dynamic>? ?? [];
    return Workspace(
      workspaceType: 'pipeline',
      title: 'Work Pipeline',
      sections: [
        WorkspaceSection(
          id: 'pipeline_items',
          components: itemsData.isEmpty 
              ? [const TextComponent(text: 'No pipeline items match.', style: TextComponentStyle.caption)]
              : itemsData.map((map) {
                  return TaskRefComponent(taskId: map['id'] as String);
                }).toList(),
        ),
      ],
    );
  }

  Workspace _composeWaitingOn(ToolSuccess result, AssistantContext context) {
    final itemsData = result.data?['items'] as List<dynamic>? ?? [];
    return Workspace(
      workspaceType: 'waiting_on',
      title: 'Waiting On',
      sections: [
        WorkspaceSection(
          id: 'waiting_items',
          components: itemsData.isEmpty
              ? [const TextComponent(text: 'You are not waiting on anything.', style: TextComponentStyle.caption)]
              : itemsData.map((map) {
                  return TaskRefComponent(taskId: map['id'] as String);
                }).toList(),
        ),
      ],
    );
  }

  Workspace _composeSchedule(ToolSuccess result, AssistantContext context) {
    final itemsData = result.data?['items'] as List<dynamic>? ?? [];
    return Workspace(
      workspaceType: 'schedule',
      title: 'Schedule',
      sections: [
        WorkspaceSection(
          id: 'schedule_items',
          components: itemsData.isEmpty
              ? [const TextComponent(text: 'Nothing scheduled for this timeframe.', style: TextComponentStyle.caption)]
              : itemsData.map((map) {
                  return TaskRefComponent(taskId: map['id'] as String);
                }).toList(),
        ),
      ],
    );
  }

  Workspace _composePlanning({
    ToolSuccess? pipelineResult,
    ToolSuccess? waitingOnResult,
    ToolSuccess? scheduleResult,
    ToolSuccess? taskListResult,
    required AssistantContext context,
  }) {
    final sections = <WorkspaceSection>[];

    // 1. Schedule Section
    if (scheduleResult != null) {
      final items = scheduleResult.data?['items'] as List<dynamic>? ?? [];
      sections.add(WorkspaceSection(
        id: 'planning_schedule',
        title: 'SCHEDULE',
        components: items.isEmpty
            ? [const TextComponent(text: 'No events.', style: TextComponentStyle.caption)]
            : items.map((map) => TaskRefComponent(taskId: map['id'] as String)).toList(),
      ));
    }

    // 2. Tasks Section
    if (taskListResult != null) {
      final items = taskListResult.data?['tasks'] as List<dynamic>? ?? [];
      sections.add(WorkspaceSection(
        id: 'planning_tasks',
        title: 'PRIORITY TASKS',
        components: items.isEmpty
            ? [const TextComponent(text: 'No tasks.', style: TextComponentStyle.caption)]
            : [
                ChecklistComponent(
                  items: items.map((map) => ChecklistItem(
                    label: map['title'] as String? ?? 'Unknown',
                    taskId: map['id'] as String?,
                    checked: map['status'] == TaskStatus.completed.toFirestoreString(),
                  )).toList(),
                )
              ],
      ));
    }

    // 3. Pipeline Section
    if (pipelineResult != null) {
      final items = pipelineResult.data?['items'] as List<dynamic>? ?? [];
      sections.add(WorkspaceSection(
        id: 'planning_pipeline',
        title: 'PIPELINE',
        components: items.isEmpty
            ? [const TextComponent(text: 'No active projects.', style: TextComponentStyle.caption)]
            : items.map((map) => TaskRefComponent(taskId: map['id'] as String)).toList(),
      ));
    }

    // 4. Waiting On Section
    if (waitingOnResult != null) {
      final items = waitingOnResult.data?['items'] as List<dynamic>? ?? [];
      sections.add(WorkspaceSection(
        id: 'planning_waiting',
        title: 'BLOCKERS & WAITING',
        components: items.isEmpty
            ? [const TextComponent(text: 'Nothing blocking.', style: TextComponentStyle.caption)]
            : items.map((map) => TaskRefComponent(taskId: map['id'] as String)).toList(),
      ));
    }

    return Workspace(
      workspaceType: 'planning',
      title: 'Planning Overview',
      sections: sections,
    );
  }
}

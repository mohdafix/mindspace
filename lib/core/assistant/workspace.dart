/// The state of a workspace in its lifecycle.
enum WorkspaceState { active, collapsed, completed, dismissed, expired }

/// A workspace is a temporary, contextual representation of the user's
/// current intent and relevant application state.
///
/// It is a domain model, NOT a Flutter widget.
/// Rendering is handled separately by [WorkspaceRenderer].
class Workspace {
  final int schemaVersion;
  final String workspaceType;
  final String? title;
  final List<WorkspaceSection> sections;
  final List<WorkspaceAction> actions;
  final WorkspaceState state;

  const Workspace({
    this.schemaVersion = 1,
    required this.workspaceType,
    this.title,
    this.sections = const [],
    this.actions = const [],
    this.state = WorkspaceState.active,
  });

  Workspace copyWith({
    int? schemaVersion,
    String? workspaceType,
    String? title,
    List<WorkspaceSection>? sections,
    List<WorkspaceAction>? actions,
    WorkspaceState? state,
  }) {
    return Workspace(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      workspaceType: workspaceType ?? this.workspaceType,
      title: title ?? this.title,
      sections: sections ?? this.sections,
      actions: actions ?? this.actions,
      state: state ?? this.state,
    );
  }
}

/// A named section within a workspace containing components.
class WorkspaceSection {
  final String id;
  final String? title;
  final List<WorkspaceComponent> components;

  const WorkspaceSection({
    required this.id,
    this.title,
    this.components = const [],
  });
}

/// An action that can be performed from a workspace.
class WorkspaceAction {
  final String id;
  final String label;
  final String actionType;
  final Map<String, dynamic> params;
  final String? icon;
  final bool requiresConfirmation;

  const WorkspaceAction({
    required this.id,
    required this.label,
    required this.actionType,
    this.params = const {},
    this.icon,
    this.requiresConfirmation = false,
  });
}

/// Base class for all workspace components.
/// Components should reference domain data by ID where possible
/// rather than embedding inline copies of application state.
sealed class WorkspaceComponent {
  const WorkspaceComponent();
}

/// Plain text content.
class TextComponent extends WorkspaceComponent {
  final String text;
  final TextComponentStyle style;

  const TextComponent({required this.text, this.style = TextComponentStyle.body});
}

enum TextComponentStyle { body, heading, subheading, caption, emphasis }

/// References a task by ID — the renderer resolves the current state.
class TaskRefComponent extends WorkspaceComponent {
  final String taskId;

  const TaskRefComponent({required this.taskId});
}

/// A metric/stat display.
class MetricComponent extends WorkspaceComponent {
  final String label;
  final String value;
  final String? icon;
  final String? color;

  const MetricComponent({
    required this.label,
    required this.value,
    this.icon,
    this.color,
  });
}

/// A checklist of items.
class ChecklistComponent extends WorkspaceComponent {
  final List<ChecklistItem> items;

  const ChecklistComponent({required this.items});
}

class ChecklistItem {
  final String label;
  final bool checked;
  final String? taskId;

  const ChecklistItem({
    required this.label,
    this.checked = false,
    this.taskId,
  });
}

/// A dynamic collection of tasks.
class TaskCollectionComponent extends WorkspaceComponent {
  final List<String> taskIds;
  final String layout; // 'list', 'kanban', 'table'

  const TaskCollectionComponent({
    required this.taskIds,
    this.layout = 'list',
  });
}

/// A quick action button within a workspace.
class QuickActionComponent extends WorkspaceComponent {
  final String label;
  final String actionId;
  final String? icon;

  const QuickActionComponent({
    required this.label,
    required this.actionId,
    this.icon,
  });
}

/// An alert/notification within a workspace.
class AlertComponent extends WorkspaceComponent {
  final String message;
  final AlertSeverity severity;

  const AlertComponent({required this.message, this.severity = AlertSeverity.info});
}

enum AlertSeverity { info, warning, error, success }

/// A section divider.
class DividerComponent extends WorkspaceComponent {
  const DividerComponent();
}

/// References a person/contact by ID.
class PersonRefComponent extends WorkspaceComponent {
  final String contactId;

  const PersonRefComponent({required this.contactId});
}

/// References a pipeline/work item by ID.
class WorkItemRefComponent extends WorkspaceComponent {
  final String taskId;

  const WorkItemRefComponent({required this.taskId});
}

/// References a List entity by ID.
class ListRefComponent extends WorkspaceComponent {
  final String listId;

  const ListRefComponent({required this.listId});
}

// ---------------------------------------------------------------------------
// Generative UI Components
// ---------------------------------------------------------------------------

class ChartSeries {
  final String name;
  final List<num> dataPoints;
  final String colorHex;

  const ChartSeries({
    required this.name,
    required this.dataPoints,
    required this.colorHex,
  });
}

class ChartComponent extends WorkspaceComponent {
  final String title;
  final String type; // 'line', 'bar'
  final List<String> xAxisLabels;
  final List<ChartSeries> series;

  const ChartComponent({
    required this.title,
    this.type = 'line',
    required this.xAxisLabels,
    required this.series,
  });
}

class InteractiveCalculatorComponent extends WorkspaceComponent {
  final String title;
  final String calculatorType; // e.g., 'loan_calculator'
  final Map<String, dynamic> initialParams;

  const InteractiveCalculatorComponent({
    required this.title,
    required this.calculatorType,
    required this.initialParams,
  });
}

class AreaTakeoffItem {
  final String description;
  final String dimensions;
  final double areaSqM;

  const AreaTakeoffItem({
    required this.description,
    required this.dimensions,
    required this.areaSqM,
  });
}

class AreaTakeoffComponent extends WorkspaceComponent {
  final String title;
  final List<AreaTakeoffItem> items;
  final double totalAreaSqM;

  const AreaTakeoffComponent({
    required this.title,
    required this.items,
    required this.totalAreaSqM,
  });
}

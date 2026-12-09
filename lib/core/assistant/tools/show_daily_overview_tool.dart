import 'package:mindspace/core/assistant/tools/tool.dart';

/// Tool: show_daily_overview
///
/// Indicates that the assistant should render the daily overview workspace.
/// This tool doesn't query data itself; it just returns a signal to the
/// orchestrator and composer to render the predefined daily overview.
class ShowDailyOverviewTool extends AssistantTool {
  @override
  AssistantCapability get definition => const AssistantCapability(
    name: 'show_daily_overview',
    description: 'Use this tool when the user asks for a daily overview, '
        'wants to know what to focus on today, or asks for a general status update.',
    category: ToolCategory.read,
    inputSchema: {
      'type': 'object',
      'properties': {},
    },
  );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    // Return a structured success indicating the type is a workspace.
    // The WorkspaceComposer will see this and build the Daily Overview.
    return const ToolSuccess(
      entityType: 'workspace_daily',
      message: 'Here is your daily overview.',
    );
  }
}

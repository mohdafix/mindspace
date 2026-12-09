import 'package:mindspace/core/assistant/tools/tool.dart';

class RenderAreaTakeoffTool implements AssistantTool {
  @override
  AssistantCapability get definition => const AssistantCapability(
        name: 'render_area_takeoff',
        description: 'Renders an interactive area takeoff data table. Use this when you have calculated areas (e.g. from a blueprint, drawing, or user request) and want to present the breakdown beautifully.',
        category: ToolCategory.read,
        inputSchema: {
          'type': 'object',
          'properties': {
            'title': {
              'type': 'string',
              'description': 'Title of the takeoff, e.g., "Kitchen Area Breakdown".'
            },
            'items': {
              'type': 'array',
              'items': {
                'type': 'object',
                'properties': {
                  'description': {'type': 'string'},
                  'dimensions': {'type': 'string', 'description': 'e.g., "1.5m x 0.9m"'},
                  'areaSqM': {'type': 'number'}
                },
                'required': ['description', 'dimensions', 'areaSqM']
              }
            },
            'totalAreaSqM': {
              'type': 'number'
            }
          },
          'required': ['title', 'items', 'totalAreaSqM'],
        },
      );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> arguments) async {
    // We just pass this data directly to the composer to be rendered as a Generative UI.
    return ToolSuccess(
      entityType: 'area_takeoff',
      message: 'Generated area takeoff.',
      data: arguments,
    );
  }
}

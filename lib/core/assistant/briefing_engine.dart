import 'package:mindspace/core/assistant/ai_engine.dart';
import 'package:mindspace/core/assistant/context_engine.dart';

/// Service responsible for generating the AI Daily Briefing.
class BriefingEngine {
  final AiEngine _aiEngine;
  final ContextEngine _contextEngine;

  BriefingEngine({
    required AiEngine aiEngine,
    required ContextEngine contextEngine,
  })  : _aiEngine = aiEngine,
        _contextEngine = contextEngine;

  /// Generates a fresh, conversational daily briefing.
  Future<String> generateBriefing() async {
    final context = await _contextEngine.gather();
    
    // If absolutely nothing is happening, provide a default minimal greeting to save tokens
    if (context.todayTasks.isEmpty && 
        context.overdueTasks.isEmpty && 
        context.upcomingTasks.isEmpty && 
        context.waitingTasks.isEmpty &&
        context.recentMemories.isEmpty) {
      return "Good morning. You're all caught up for now. What's on your mind?";
    }

    final systemPrompt = '''
You are Mindspace, a personal AI assistant for a quantity surveyor (QS).
Your task is to write a short, 2-3 sentence "Daily Briefing" for the user based on their current context.

Guidelines:
1. Be concise, professional, and conversational. Use a warm greeting.
2. Synthesize the most important information: overdue items, things due today, pipeline blockers, or meetings.
3. DO NOT list every single task. Summarize (e.g., "You have 3 urgent claims to review").
   NO HALLUCINATION: only reference tasks, counts, names, and deadlines that appear in
   the USER CONTEXT below. Never invent or inflate numbers, projects, or activity. If the
   context is light, keep the briefing short rather than fabricating items.
4. **Interactive Links:** You must wrap actionable phrases in markdown links using specific action URIs so the user can tap them. 
   Supported URIs:
   - `action:urgent` (for overdue or today's tasks)
   - `action:waiting` (for blockers / waiting on others)
   - `action:pipeline` (for general pipeline/claims work)
   - `action:schedule` (for upcoming calendar/schedule)
   
   Example usage:
   "Good morning. You have [3 urgent VO quotations](action:urgent) to review today. Jasmine is also [waiting on your sign-off](action:waiting) for the Sunray project."

USER CONTEXT:
\${context.toPromptBlock()}
''';

    final request = AiEngineRequest(
      systemPrompt: systemPrompt,
      userMessage: 'Generate my daily briefing.',
    );

    try {
      final response = await _aiEngine.process(request);
      if (response is AiTextResponse) {
        return response.text;
      }
      return "Good morning. What would you like to focus on today?";
    } catch (e) {
      return "Good morning. I'm having trouble syncing your latest updates, but I'm ready to help.";
    }
  }
}

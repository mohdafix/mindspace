import 'dart:convert';

/// Centralised prompts for the AI Project Builder.
/// All prompts return structured JSON that the AiProjectBuilderService parses.

class AiBuilderPrompts {
  AiBuilderPrompts._();

  /// Prompt for Step 1: Document Understanding.
  /// Extracts factual project information from raw document text.
  /// Returns structured JSON with confidence labels.
  static String extractionPrompt(String documentText) => '''
You are an expert construction and project management analyst.
Analyse the following document and extract ALL of the information listed below.

For each field, return:
- "value": the extracted value (string, number, or null)
- "confidence": one of:
  - "document_confirmed" — explicitly stated in the document
  - "ai_inference" — reasonably inferred from context
  - "not_found" — not present in the document

Fields to extract:
{
  "project_name": { "value": ..., "confidence": ... },
  "client": { "value": ..., "confidence": ... },
  "project_type": { "value": ..., "confidence": ... },
  "scope_summary": { "value": ..., "confidence": ... },
  "location": { "value": ..., "confidence": ... },
  "contract_value": { "value": ..., "confidence": ... },
  "start_date": { "value": ..., "confidence": ... },
  "end_date": { "value": ..., "confidence": ... },
  "work_categories": { "value": [...], "confidence": ... },
  "quantities": { "value": [...], "confidence": ... },
  "key_items": { "value": [...], "confidence": ... },
  "missing_critical_info": ["list of important things not found in document"]
}

Rules:
- Do NOT invent information. If unsure, use "ai_inference" or "not_found".
- Do NOT add fields not listed above.
- Return ONLY valid JSON. No markdown, no explanation.

DOCUMENT:
${documentText.length > 12000 ? documentText.substring(0, 12000) : documentText}
''';

  /// Prompt for Step 2: AI Interview — generate ONE question at a time.
  /// Returns JSON with question, type, and optional quick_replies.
  static String nextQuestionPrompt({
    required Map<String, dynamic> extraction,
    required List<Map<String, dynamic>> answeredSoFar,
    required List<String> stillMissing,
  }) =>
      '''
You are helping a user define a construction/project management project in Mindspace.
You have extracted information from a document. Some information is still missing or unclear.

Extracted so far:
${jsonEncode(extraction)}

Already asked and answered:
${jsonEncode(answeredSoFar)}

Still missing or unclear:
${stillMissing.join(', ')}

Task:
- Ask ONE question to clarify the most important missing item.
- If nothing is missing, return null.
- Be conversational and specific — reference project details where possible.
- Offer quick_replies when appropriate (yes/no, short choices).

Return ONLY this JSON:
{
  "question": "...",
  "question_type": "text | choice | confirm",
  "topic": "the field this question clarifies",
  "quick_replies": ["option1", "option2"] // optional, omit if not applicable
}

If ALL required information is collected, return: null
''';

  /// Prompt for Step 3: Generate a complete project structure proposal.
  /// Returns a full JSON proposal including flow stages and trackers.
  static String proposalPrompt({
    required Map<String, dynamic> extraction,
    required List<Map<String, dynamic>> decisions,
  }) =>
      '''
You are a construction project management expert. Based on the information below,
propose a complete project structure for the Mindspace app.

Extracted Information:
${jsonEncode(extraction)}

User Decisions:
${jsonEncode(decisions)}

Generate a complete project proposal as JSON:
{
  "project_fields": {
    "name": "...",
    "client": "...",
    "description": "concise 1-2 sentence summary",
    "contract_value": 0.0 or null,
    "start_date": "YYYY-MM-DD or null",
    "end_date": "YYYY-MM-DD or null"
  },
  "flow_stages": [
    { "label": "...", "order": 1 },
    ...
  ],
  "trackers": [
    {
      "name": "...",
      "format": "checklist | status_list | progress_list | table",
      "ai_reasoning": "why this format was chosen",
      "status_options": ["...", "..."] or [],
      "columns": [ { "key": "...", "label": "...", "type": "text|number|boolean|status", "order": 0 } ] or [],
      "entries": [ { "label": "..." } ]
    }
  ]
}

Rules:
- Flow: Use the default 6-stage flow (Quotation → Award Decision → Awarded → Start Work → Completed → Closed) UNLESS the project type strongly warrants a different flow. If custom, explain why.
- Trackers: Propose only trackers that are clearly needed. Do not over-engineer.
- Format choice: checklist for simple task lists, status_list for items with multiple states (e.g. BQ items), progress_list when % matters, table when multiple columns are needed.
- Do NOT create trackers for general task management — tasks are handled separately.
- Maximum 6 trackers.
- Return ONLY valid JSON. No markdown, no explanation outside the JSON.
''';
}

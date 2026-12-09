# Data Consistency Audit and Implementation Plan

This plan addresses the data consistency and flow issues across Mindspace, fulfilling the invariant rules you established.

## User Review Required

> [!IMPORTANT]
> - **Schema Migration:** We are introducing `scheduledDate` and `startTime` fields, and explicitly renaming the internal quadrant field to `manualQuadrant`. I will implement a seamless mapping so existing tasks don't break.
> - **Overdue Logic:** Overdue will strictly mean: `TaskStatus != completed` AND `dueDate` has passed. Scheduled dates do not trigger overdue status.

## Open Questions

None at this stage; the requirements provided are explicitly clear.

## Proposed Changes

### Core Models

#### [MODIFY] `task_model.dart`
- **Fields added/renamed:**
  - Rename `eisenhowerQuadrant` to `manualQuadrant`.
  - Add `DateTime? scheduledDate` (planned working day).
  - Add `DateTime? startTime` (planned start time).
- **Logic:**
  - Refine `effectiveQuadrant` getter: returns `manualQuadrant` if it exists. If not, derives purely from `priority` and `dueDate`.
  - Include new fields in `copyWith`, `toMap`, and `fromMap`. (Gracefully handle legacy `eisenhower_quadrant` keys).

### Providers & Repositories

#### [MODIFY] `task_provider.dart`
- **TaskStats Overhaul:**
  - Update `overdueCount` to strictly check if `dueDate != null && dueDate < now`.
  - Update quadrant tallies to correctly map to `effectiveQuadrant`.
  - Introduce `scheduledTodayCount` (distinct from `dueTodayCount`).

#### [MODIFY] `task_repository.dart`
- Update Firestore serialization/deserialization for the new `scheduledDate`, `startTime`, and `manualQuadrant` fields.

### Screens & UI Logic

#### [MODIFY] `dashboard_screen.dart`
- Ensure all glance numbers pull straight from `taskStatsProvider`.
- Recent Activity: Enforce distinct events, stripping duplicates and ensuring they are genuinely the most recently updated items. 

#### [MODIFY] `matrix_provider.dart` & `matrix_screen.dart`
- Ensure all matrix buckets rely on `effectiveQuadrant`.
- When dragging and dropping (or assigning) a task, it explicitly sets `manualQuadrant`.
- Provide a clear way (e.g., a "Reset" or "Clear" button on the task detail dialog or matrix context menu) to set `manualQuadrant = null` and return it to automatic sorting.

#### [MODIFY] `calendar_screen.dart` (Planner)
- **Decouple from Due Date:** Planner timelines will now exclusively render based on `scheduledDate` and `startTime`.
- The vertical offset calculation will use `startTime.hour` and `startTime.minute`.
- Height is calculated using `estimatedMinutes` (duration).
- Overdue or Due Today tasks will appear in a separate "Due Today" high-impact suggestion list, independent of the schedule timeline.

#### [MODIFY] `insights_screen.dart`
- Ensure it perfectly mimics the `taskStatsProvider` numbers (matching the Matrix quadrant totals exactly).

### AI Assistant Layer

#### [MODIFY] `orchestrator.dart` & `briefing_engine.dart`
- Overhaul system prompts with an aggressive "NO HALLUCINATION" directive. 
- Ensure the prompt explicitly instructs the LLM: "For factual queries (e.g. 'What is my schedule?', 'What are my projects?'), you MUST use the appropriate tool to retrieve data FIRST. Never invent facts."

### Testing

#### [MODIFY] `data_consistency_test.dart`
- Add rigorous unit tests for the invariants:
  - `effectiveQuadrant` resolution (manual vs automatic).
  - Planner filtering (checks `scheduledDate` instead of `dueDate`).
  - Overdue classification.

## Verification Plan

### Automated Tests
- Run `flutter test test/data_consistency_test.dart` to assert exact counts and quadrant routing.
- Run `flutter test` across the suite to ensure no regressions.

### Manual Verification
- Launch the app and create a task with High Priority + Due Tomorrow -> Verify it automatically routes to Do First.
- Drag that task to Delegate -> Verify `manualQuadrant` is set and it moves.
- Clear `manualQuadrant` -> Verify it jumps back to Do First.
- Set a task's `dueDate` to today, but DO NOT schedule it -> Verify it doesn't clutter the Planner timeline.
- Assign `scheduledDate` and `startTime` -> Verify it plots perfectly on the Planner.
- Ask the AI "What tasks do I have?" -> Verify it triggers the search tool rather than hallucinating an answer.

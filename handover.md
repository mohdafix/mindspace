# Mindspace — Handover Notes (for AI-assisted expansion)

Last updated: 2026-09-12 · Current state: functional MVP, `flutter analyze` clean (only pre-existing info lints), all 4 widget tests pass. Developer builds the release APK manually.

---

## 0. UPDATE — 2026-12 (new "OS" architecture + navigation wiring)

The app grew well beyond the September MVP. This section supersedes anything below it that conflicts; §1–§12 still describe the task/memory/AI fundamentals, which remain accurate.

**What's new since September**
- **AI Assistant ("OS") layer** under `lib/core/assistant/`: an `Orchestrator` + `AiEngine` that calls a **Firebase Cloud Function** (`functions/index.js`, `processAiRequest`) which holds the OpenAI key as a server-side secret. The old client-side OpenRouter key flow (§7) is superseded for the assistant; the key no longer lives in `shared_preferences`. Tools live in `lib/core/assistant/tools/` and render interactive UI via `lib/core/assistant/ui/`.
- **New features**: Eisenhower **Matrix** (`features/matrix`), **Insights** (`features/insights`), **Projects + flows + trackers** (`features/projects`), **Lists** (`features/lists`), **Work Pipeline** (`features/work`). Dashboard replaces the old reorderable Home (`features/home/screens/dashboard_screen.dart`).
- **Task model additions**: `scheduledDate`, `startTime`, `manualQuadrant` (renamed from `eisenhowerQuadrant`, legacy key still read). `effectiveQuadrant` getter returns the manual override or derives from priority/dueDate. `copyWith(clearManualQuadrant: true)` resets to automatic. `TaskRepository.updateTask` clears these via `FieldValue.delete()`.

**Navigation (current)** — `router/app_router.dart` + `core/widgets/main_layout.dart`
- Bottom nav / sidebar (5 slots): **Home** (dashboard), **Projects**, center **Assistant** FAB (`/assistant`), **Tasks**, **Planner** (calendar).
- Pushed routes reached from the Dashboard: **Settings** (`/settings` → `MoreScreen`, header gear icon — this is where sign-out + theme + AI provider live), **Matrix** (`/matrix`), **Insights** (`/insights`), **Mind** (`/mind`). All four have a back button. Also `/work-pipeline`, `/plan/review`, `/settings/home`.
- NOTE: Matrix / Insights / Mind / Settings were previously built but **orphaned** (no route, unreachable). They are now wired in via Dashboard "Quick views" cards + the Settings gear. If you add another standalone view, add a route here and a Dashboard entry point, or it will be unreachable.

**Making the AI actually work (required one-time ops)**
The assistant/briefing do nothing until the Cloud Function is deployed with a key. Firebase project id: `mindspace-9974f`.
```bash
# 1. Firebase must be on the Blaze (pay-as-you-go) plan — v2 functions require it.
# 2. Set the OpenAI key as a Functions secret:
firebase functions:secrets:set OPENAI_API_KEY   # paste your sk-... key when prompted
# 3. Install deps and deploy:
cd functions && npm install && cd ..
firebase deploy --only functions
```
The client posts to `https://us-central1-mindspace-9974f.cloudfunctions.net/processAiRequest` with the Firebase ID token as a Bearer header; the function validates auth, calls OpenAI (`gpt-4o-mini` default), and returns text or tool calls. Client (`ai_engine.dart`) and function (`index.js`) share one contract: `{data:{...}}` request, `{result:{type,text|calls}}` response — keep them in sync if you change either.

**Health as of this update**: `flutter analyze` → no errors (9 pre-existing cosmetic warnings/infos); `flutter test` → 23/23 pass. `functions/node_modules` and `.firebase/` are now gitignored.

---

See the companion file `HANDOVER-AI.md` for the AI-knowledge map if you created one; otherwise read this document in full before changing code.

---

## 1. What the app is

**Mindspace** is a personal productivity assistant for a **quantity surveyor** (construction industry). It combines:

- **Capture**: paste text or pick a photo → AI extracts **tasks** + **memories** → user reviews/edits/saves each suggestion.
- **Tasks**: full lifecycle (inbox/todo/in-progress/waiting/completed), priority, type, due date, reminders, quote lifecycle, deferred, repeating routines, bills.
- **Mind**: long-term memory store (projects, people, companies, prices/preferences) tagged and searchable.
- **AI Planner**: generates a curated daily plan ("Today's 3" focus, ordered or time-blocked) and a day review; user approves before saving.
- **Chat**: memory-grounded assistant; answers cite (and respect) saved memories/tasks; can suggest catch-up tasks/memories.
- **Home dashboard**: reorderable sections (Mind status, Stats, Today's 3, Bills, AI Planner, Follow-ups) + one-tap capture bar.
- **Notifications**: per-task reminders (one-shot + repeating daily/weekly/monthly), morning daily digest, deep-link to task.
- **Bills**: payment-type tasks billable as recurring monthly; Mark-Paid rolls the next instance forward; outstanding total on Home.

## 2. Tech stack

- **Flutter** (Dart SDK ^3.12.2), Material 3, single `lib/` package named `mindspace`, version `0.1.0+1`.
- **State**: Riverpod 2.6.1 (`flutter_riverpod`). Providers + controllers pattern. ⚠️ In 2.6.1 `Ref` and `WidgetRef` are **separate, unrelated types** — do not mix them (see §9).
- **Backend**: Firebase Auth (email/password), Cloud Firestore (no security rules requirements beyond Firebase defaults in the snippet), Firebase Storage (media), Firebase Core.
- **Storage**: `shared_preferences` for local settings (API key, model, base URL, theme).
- **Routing**: go_router 17 (StatefulShellRoute.indexedStack for bottom tabs).
- **AI**: custom `AiService` abstraction. Real impl = **OpenRouter** (OpenAI-compatible API) over `http`. Fallback = `MockAiService` (returns canned data when no key configured — app works offline/demo).
- **Notifications**: `flutter_local_notifications` ^19, `timezone`, `flutter_timezone`.
- **Calendar**: `table_calendar`. **Media**: `image_picker`, `cached_network_image`. **Utils**: `intl`, `uuid`.

## 3. Folder layout (follow this structure for new features)

```
lib/
  main.dart                  # Firebase init, NotificationService init, tap → deep link
  app.dart                   # MindspaceApp: theme switch + daily digest scheduling
  firebase_options.dart      # generated Firebase config
  core/
    models/                  # task, memory, project, contact, ai_models, chat_message
    services/                # ai_service (abstract), open_router_service, mock_ai_service,
                             #   notification_service, firestore_service, media_storage
    providers/               # shared_preferences_provider
    theme/                   # app_theme, app_colors, app_text_styles, app_spacing, theme_provider
    utils/                   # date_utils (AppDateUtils.formatRelative etc.), extensions
    widgets/                 # shared: app_card, task_card, status_badge, priority_badge,
                             #   section_header, pill_button, memory_card, main_layout,
                             #   loading_shimmer, empty_state, capture_bar
  features/
    auth/                    # splash/login/register + auth_provider
    home/                    # screens (home, home_customize), widgets (stat_card, mind_status_card,
                             #   greeting_header, follow_up_list, bills_card), providers,
                             #   repositories (home_layout_repository), models (home_section)
    tasks/                   # screens (tasks, create_task, task_detail), providers, repositories,
                             #   widgets (task_filter_chips)
    calendar/                # calendar_screen (table_calendar + task dots)
    mind/                    # mind_screen, memory_list_screen, mind_category_card, provider + repo
    capture/                 # capture_sheet, ai_result_screen, providers (capture_provider,
                             #   mind_context_provider)
    chat/                    # chat_screen, chat_provider, repository, chat_message_model
    planner/                 # daily_planner_card (home widget), plan_review_screen, provider, repo
    projects/                # project provider + repository (used for projects/tags)
    more/                    # settings screen: AI provider/key/model, theme, sign-out
    contact/ (future)        # contacts feature stubs
  router/app_router.dart     # all routes
```

**Convention for each feature**: `screens/`, `widgets/`, `providers/`, `repositories/` (or `models/`). Repository talks to Firestore; provider exposes `Provider`/`AsyncNotifier`; screens are `ConsumerStatefulWidget`.

## 4. Firestore schema (all user-scoped under `users/{uid}/`)

| Collection | Doc shape (fields) |
|---|---|
| `tasks` | `title`, `status` (`inbox/todo/in_progress/waiting/completed/cancelled`), `priority` (`low/med/high/urgent`), `type` (`task/follow_up/call/message/purchase/payment/appointment/personal/work`), `due_date`, `reminder_date`, `description`, `project_id`, `contact_id`, `quote_status` (`none/draft/sent/follow_up/won/lost`), `client_name`, `amount`, `repeat` (`none/daily/weekly/monthly`), `tags[]`, `created_at`, `updated_at`, `completed_at`, `parent_task_id`, `source` (`manual/capture/ai/repeat`), `ai_generated`, `deferred_count`, `estimated_minutes`, `waiting_for` |
| `memories` | `title`, `content`, `category` (`project/person/company/information/preference/note/document`), `project_id`, `contact_id`, `company_id`, `related_task_ids[]`, `related_memory_ids[]`, `tags[]`, `source`, `importance` (1–5), `confidence` (0–1), `created_at`, `updated_at`, `last_used_at`, `ai_generated` |
| `chat_messages` | `role` (`user/assistant`), `content`, `suggested_tasks[]` (serialized AiSuggestedTask), `suggested_memories[]`, `created_at` (ISO string) |
| `daily_plans` | doc id = ISO date (`2026-09-12`); `planned_tasks[]`, `planned_blocks[]`, `observations[]`, `suggestions[]`, `mode` (`ordered/time_blocked`), `date`, `created_at` |
| `settings/home` (doc `home` in `settings`) | `home_section_order` (string[] of section names) |
| `projects` | `name`, `client_id`, `color`, timestamps (project/tag entities) |
| `contacts` | `name`, `company_id`, `email`, phone, notes (stub — not wired into a UI yet) |

Firestore time fields under `tasks`/`memories` use **Timestamp**; `daily_plans`/`chat_messages` use ISO strings (match the model serializer!). Field names are snake_case in DB, camelCase in Dart.

## 5. Routing (go_router, `router/app_router.dart`)

Root-level (full-screen, `parentNavigatorKey: rootNavigatorKey`): `/`, `/login`, `/register`, `/plan/review`, `/chat`, `/settings/home`, `/tasks/create`, `/tasks/:id/edit`, `/tasks/:id`.

`StatefulShellRoute.indexedStack` bottom-tab branches: `/home`, `/tasks`, `/calendar`, `/mind`, `/more` (rendered inside `MainLayout`).

Auth redirect: not signed in → `/login`; signed in → `/home` from `/` or login/register.

## 6. Screens & UI inventory (tab by tab)

### Home (`/home`) — `home_screen.dart`
- `GreetingHeader` (name, subtitle, **trailing tune icon → `/settings/home`**).
- Ordered sections via `_sectionSlivers` (see §8). RefreshIndicator → invalidates `taskListProvider`/`todayTasksProvider`.
- `CaptureBar` at bottom → opens capture sheet (text + image pick).
- Pull-to-refresh, many sections are tappable (Mind status → `/tasks`, StatCards → `/tasks`, Today's-3 rows → task detail, Bills rows → task detail, FollowUps → task detail).
- Today's-3: tap circle check → `completeTask` (rolls repeating tasks forward); check counts are per-section.

### Tasks (`/tasks`) — `tasks_screen.dart`
- Filter chips: All / Today / Upcoming / Inbox / **Bills** / Completed.
- Search box (title+description+tags).
- Rows are `Dismissible`: swipe **left→right = Tomorrow** (defer +1 day), **right→left = Done** (complete). Snackbars speak per type (Payment → "Paid — next monthly bill scheduled").
- Card shows repeat chip, first tag, deferred ×N chip, quote-status/client chip.
- FAB `+` → `/tasks/create`.

### Task detail (`/tasks/:id`) — `task_detail_screen.dart`
- AppBar: edit pencil → `/tasks/:id/edit` (prefills all fields).
- Info: status, priority, type, tags, client, amount (R formatted), quote lifecycle stepper, description, due date, repeat badge.
- Actions: **Complete / Mark Paid** (Payment type; rolls repeating forward), Defer, Edit, Delete (deletes task + cancels its notifications).
- Enforce: editing a repeating/finalized task reschedules reminders after save.

### Create / Edit task (`/tasks/create`, `/tasks/:id/edit`) — `create_task_screen.dart`
- Fields: title, description, priority, type, project (tag selector), due date, reminder, client name, amount (R), repeat (None/Daily/Weekly/Monthly; disabled until a due date), quote status, tags.
- On save: `createTask` (new) or `updateTask` (edit, which does `FieldValue.delete()` for removed/null fields — so clearing client/amount/repeat/date actually persists). Reschedules/clears notifications based on reminder change.
- Repeat hint: "Shown to auto-create the next occurrence when you complete it."

### Calendar (`/calendar`) — table_calendar with task dots + day detail list.

### Mind (`/mind`) — `mind_screen.dart`
- Category tiles (project/person/company/information/preference/note/document) + memory list + search. `memory_list_screen.dart` supports add/edit/delete + AI-generated memory cards.

### Chat (`/chat`) — full-screen assistant
- Oldest-first message stream (lim 200). Each assistant message may render "suggested tasks/memories" chips with a Save action.
- Input: text + optional roleplay. `ChatController.send` persists user msg, builds `mindContextProvider` hints, calls `aiService.chat`, persists assistant reply + suggestions.
- Clear-conversation action.

### More / Settings (`/more`)
- AI Provider (OpenRouter / OpenAI), **OpenRouter API key** (configured/not), **AI Model** string, Theme (mode + color), About, Sign Out.
- Keys/models read from `shared_preferences` keys: `openrouter_api_key`, `openrouter_model`, `ai_base_url`. Model default `google/gemini-2.5-flash:free`.

### AI Planner (home card + `/plan/review`)
- `DailyPlannerCard` (Home): mode chip (Ordered / Time-blocked), includes-memories toggle, "Generate" → `/plan/review`. If plan exists for today it shows in the card.
- `PlanReviewScreen`: reorder planned blocks (up/down), save; `planProvider` generates via `aiService.planDay` / `reviewDay`; persisted `daily_plans/{date}`.
- Day review flow (observations + suggestions).

### Capture (`capture_bar` → `capture_sheet` → `ai_result_screen`)
- Sheet: text field + image pick (from camera/gallery) + preset chips (Auto/Task/Memory/Note).
- `ai_result_screen`: shows suggested tasks (check-box, title, priority, type, due, project, **client, amount**, **reasoning line with lightbulb icon**) + suggested memories (with reasoning); edit any; save selected → real `Task`/`Memory` via `TaskRepository`/`MindRepository`. Also supports follow-up refinement ("what did I miss?").

## 7. AI integration

### Interface — `core/services/ai_service.dart`
```dart
abstract class AiService {
  Future<AiAnalysisResult> analyzeText(String input, {List<String>? contextHints, CapturePreset preset, bool concise, bool deep});
  Future<AiAnalysisResult> analyzeImage(String imageUrl, {List<String>? contextHints, CapturePreset preset, bool deep});
  Future<AiAnalysisResult> followUp(String userMessage, {String? context, List<String>? contextHints});
  Future<AiChatResult> chat(String userMessage, {List<String>? contextHints, List<Map<String,String>>? history});
  Future<AiPlanningResult> planDay(PlanRequest request);
  Future<AiPlanningResult> reviewDay(PlanRequest request);
  Future<String> generateSuggestion(String prompt, {List<String>? contextHints});
}
```
**Every method must be implemented by any new provider** (currently: `OpenRouterService`, `MockAiService`). Adding a param to the interface = update BOTH implementations or the app won't compile.

### OpenRouter service — `core/services/open_router_service.dart`
- POST `{baseUrl}/chat/completions` (OpenAI format). Headers: `Authorization: Bearer <key>`, plus `HTTP-Referer` + `X-Title` for OpenRouter.
- Shared prompt parts (aim for consistency when editing prompts):
  - `_persona` — hedges: QS/construction domain knowledge (BOQ, RFI, NCR, variations, claims, provisional sums, payment terms, lead times). Anti-hallucination clause.
  - `_sharedAnalysisRules` — due-date inference (explicit date/day / "asap/urgent/today" → today / "tomorrow" → tomorrow / **never invent**) + final self-check ("re-read input, dedupe, only JSON").
  - `_analysisSchema` — JSON schema: `classification`, `tasks[]` (title, description, priority, type, due_date, project, **client_name**, **amount**, **confidence**, **reasoning**), `memories[]` (title, content, category, **confidence**, **reasoning**).
  - `_contextBlock(contextHints)` — renders saved mind context (memories + tasks), capped ~7000 chars.
- `analyzeText`: concatenates persona + optional preset instruction (`_presetInstruction`) + shared rules + context block + schema → `_chat(system, input, model: deep ? deepModel : null)` → `_parseAnalysisResponse`.
- `analyzeImage`: same prompt assembly with vision (`_chatWithImage`).
- `followUp`: persona + prior extraction + shared rules + schema, context-injected.
- `chat`: persona + memory-aware grounding prompt ("answer from context; if not in context say so and suggest what to capture") + schema with answer/tasks/memories.
- `_parseAnalysisResponse` / `_parseChatResponse`: try/catch JSON → `AiAnalysisResult/AiChatResult` (confidence `?? 0.9`, amount via `(as num?)?.toDouble()`, resilient to missing fields).
- `deepModel` defaults `'openai/gpt-4o-mini'`; used when `deep: true` (better model for noisy inputs).

### Mock service — `core/services/mock_ai_service.dart`
- Canned (demo) responses so the whole flow works without an API key. **Signature parity** with interface is mandatory.

### Provider wiring — `features/capture/providers/capture_provider.dart`
- `openRouterKeyProvider`, `openRouterModelProvider`, `aiBaseUrlProvider` (all backed by `shared_preferences`).
- `aiServiceProvider`: key present → `OpenRouterService(apiKey, model, baseUrl)`; else `MockAiService`.

### Mind-context grounding — `features/capture/providers/mind_context_provider.dart`
- `buildMindContext(Ref)` → list of strings (memories "title: content" + active tasks "title (due …)").
- Exposed as `mindContextProvider`; call sites use `ref.read(mindContextProvider)` (chat, capture bars, planner). **Do not call `buildMindContext(WidgetRef)`** (type error; see §9). New AI call sites should consume this provider.

## 8. Home dashboard — focus-first layout + reorderable sections

- **Layout** (`home_screen.dart`): Greeting → pinned **Focus** card (most urgent tasks due today/overdue) → pinned **AI Planner** → a single collapsible **"Everything else"** (Mind status, Stats, Bills, Follow-ups) → capture bar. The two pinned sections are `HomeSection.todayThree` (label "Focus") and `HomeSection.planner`.
- `models/home_section.dart`: enum `HomeSection { todayThree, planner, mindStatus, stats, bills, followUps }` with `label`, `icon`, `defaultOrder` (= enum order = focus-first). **Adding a new enum value auto-appears** inside "Everything else" via `resolveSectionOrder` in `home_layout_provider.dart` (appends unknowns to saved orders).
- Persistence: `home_layout_repository.dart` ↔ `settings/home` doc → `home_section_order` (names[]).
- `home_customize_screen.dart`: ReorderableListView, Save → `HomeLayoutController.saveOrder`. Order controls the sequence of sections *inside* "Everything else" (pinned sections always render top).
- Section renderers: `_everythingElse(...)` + `_sectionContent(...)` in `home_screen.dart` (switch per `HomeSection`). Add a new `case HomeSection.x:` there for a new section inside the group.
- `home_provider.dart`: `HomeData.fromTasks` (counts/aggregates), `todayThreeProvider` (top-3 overdue-or-today by priority), `upcomingBillsProvider` (active Payment tasks, soonest first), `homeDataProvider`.
- `BillsSection` (`home/widgets/bills_card.dart`): marks paid via `completeTask` (rolls monthly forward), snackbar "Paid — next …", outstanding total uses thousands-separated `R` formatting.

## 9. Gotchas & conventions (IMPORTANT for any assistant)

1. **Riverpod 2.6.1**: `Ref` (provider/controller world) and `WidgetRef` (widget world) are **unrelated classes**. Never pass a `WidgetRef` where a `Ref` is expected. Use `mindContextProvider` + `ref.read(...)` in widgets/controllers.
2. **`updateTask` clears removed fields** via `FieldValue.delete()` — always include new null-cleared keys there or edits won't persist.
3. **Repeating tasks roll forward on complete**, anchored to the original `dueDate` (`TaskRepository.nextOccurrence`): daily +1d, weekly +7d, monthly next month clamp to last day. New instance keeps `parentTaskId ?? task.id` and `repeat`. Monthly clamp handled.
4. **Notification ids**: repeating reminders use stable id = `2000 + (taskId.hashCode & 0x3FFFF)` so they survive roll-forward; one-shot reminders use `reminderDate.millisecondsSinceEpoch ~/ 1000`; daily digest id = `1000`. Cancel notifications when deleting a task.
5. **Digest guard**: `_scheduleDailyDigest` in `app.dart` checks `if (Firebase.apps.isEmpty) return;` — required by widget tests; don't remove.
6. **Currency is ZAR ("R")** formatted as `R 1 234.00` — helper `_formatMoney` in `bills_card.dart` (thousands separators). No global money util yet; consider extracting one.
7. **Firestore indexing**: combined `where(status != completed)` + `where(due_date range)` queries may need composite indexes in Firebase console for large datasets (task list uses compound filters elsewhere).
8. **R8/proguard**: `android/app/proguard-rules.pro` contains the keep-rules for the release build — do not regress; run `flutter build apk --release` after any Android/native change.
9. **Lints**: repo currently has ~20 pre-existing `info`-level lints (deprecated `withOpacity`, `use_null_aware_elements`, `onReorder` deprecation, one `unnecessary_string_interpolations`). Keep new code at `info`-free where possible; do not "fix" the pre-existing ones wholesale (noise in review).
10. **Tests** (run `flutter test`): 
    - `home_screen_test.dart`: builds Home, expects scroll → AI Planner (uses `scrollUntilVisible` because Today's-3 pushes content below an 800×600 viewport — preserve scroll-based discovery).
    - `full_app_home_test.dart`: full app signed-in render, guards Firebase via `Firebase.apps.isEmpty`.
    - All memory/task assertions: 4 tests total; all pass. Keep them green when refactoring.
11. **API keys**: stored in `shared_preferences` — **never** hardcode/commit secrets. Mock service avoids needing a key in dev/test. Move to secure storage if shipping publicly.
12. **Route `extra`**: edit route passes the whole `Task` in `state.extra` (`/tasks/:id/edit`). Don't rely on `pathParameters` alone there.

## 10. Build & run

```bash
flutter pub get
flutter analyze          # expect only the pre-existing infos
flutter test             # expect 4/4 pass
flutter build apk --release   # output: build/app/outputs/flutter-apk/app-release.apk
# run on device/emulator:
flutter run
```
Add your `google-services.json` (Firebase Android app) before building. First run: sign up (email/password) → configure an OpenRouter API key in **More → AI Provider** to enable real AI; otherwise the wrapper stays on the mock service.

## 11. Feature map / where to hook new work

| Want to add | Touch |
|---|---|
| New home section | `home_section.dart` (+`icon`), `home_screen.dart` `_sectionContent` (renders inside "Everything else"), widget under `features/home/widgets/` |
| New top-level tab | `app_router.dart` (new `StatefulShellBranch`), `main_layout.dart` (destination), new `features/*` folder |
| New AI capability | extend `AiService` + `OpenRouterService` + `MockAiService` + prompt parts; expose via a provider + screen |
| New task type/field | `task_model.dart` enum + `toFirestore`/`fromFirestore` + `TaskRepository.updateTask` clears + any UI that lists/creates/edit |
| New notification | `notification_service.dart`; id hygiene per §9.4 |
| Contacts/projects features | extend `features/projects/*`, `core/models/contact_model.dart` (model exists but not wired into UI) |
| Recurring dates / streaks | `TaskRepository.nextOccurrence`, per-day `daily_plans` doc pattern is the model for "per-day" state |

## 12. Suggested next steps (roadmap candidates, not yet built)

1. **Daily routine streak / on-track counter** (recommended next): derive streak from completed repeating daily tasks per day.
2. **Bills polish**: paid-history list, overdue highlight per bill amount, "Upcoming month total" stat card.
3. **Projects & contacts UI**, then link tasks/memories to projects/contacts.
4. **Chat**: streaming responses, typing indicator, richer suggestion cards.
5. **Settings**: notification time picker for digest, per-task default repeat.
6. **Onboarding/tutorial**; **secure API key storage** (flutter_secure_storage) before any public release.
7. **Backups/export**: JSON export of tasks/memories.

---
**Tip for the next AI**: read in this order → `pubspec.yaml` → `router/app_router.dart` → `core/models/*` (models first, everything depends on them) → `core/services/ai_service.dart` + `open_router_service.dart` → the feature you're changing. Keep every enum/field-name serializer pair in sync (Dart camelCase ↔ Firestore snake_case), keep `MockAiService` in parity, and re-run `flutter analyze` + `flutter test` after each change.
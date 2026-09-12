import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/services/ai_service.dart';
import 'package:mindspace/core/services/mock_ai_service.dart';
import 'package:mindspace/core/services/open_router_service.dart';
import 'package:mindspace/core/providers/shared_preferences_provider.dart';

final openRouterKeyProvider = StateProvider<String?>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return prefs.getString('openrouter_api_key');
});

final openRouterModelProvider = StateProvider<String>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return prefs.getString('openrouter_model') ?? 'google/gemini-2.5-flash:free';
});

/// API base URL. Defaults to OpenRouter (OpenAI-compatible).
/// Switch to the OpenAI endpoint to use a native OpenAI key.
final aiBaseUrlProvider = StateProvider<String>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return prefs.getString('ai_base_url') ?? 'https://openrouter.ai/api/v1';
});

final aiServiceProvider = Provider<AiService>((ref) {
  final apiKey = ref.watch(openRouterKeyProvider);
  final model = ref.watch(openRouterModelProvider);
  final baseUrl = ref.watch(aiBaseUrlProvider);

  if (apiKey != null && apiKey.isNotEmpty) {
    return OpenRouterService(apiKey: apiKey, model: model, baseUrl: baseUrl);
  }

  return MockAiService();
});

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/theme/app_theme.dart';
import 'package:mindspace/core/theme/theme_provider.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/capture/providers/capture_provider.dart';
import 'package:mindspace/core/providers/shared_preferences_provider.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Assuming authUserProvider exists and returns a user with email
    // Fallback to anonymous if not present
    final user = ref.watch(authStateProvider).valueOrNull;
    final email = user?.email ?? 'Anonymous User';

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 24, 16, 16),
                child: Text(
                  'More',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF12121A),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xFF9D4EDD).withOpacity(0.2),
                      radius: 24,
                      child: const Icon(Icons.person, color: Color(0xFF9D4EDD)),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          email,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Free Plan',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'SETTINGS',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Consumer(builder: (context, ref, _) {
                final baseUrl = ref.watch(aiBaseUrlProvider);
                final providerName = baseUrl.contains('openrouter') ? 'OpenRouter' : 'OpenAI';
                return _SettingsRow(
                  icon: Icons.cloud_outlined,
                  title: 'AI Provider',
                  subtitle: providerName,
                  onTap: () => _showProviderDialog(context, ref),
                );
              }),
              Consumer(builder: (context, ref, _) {
                final hasKey = ref.watch(openRouterKeyProvider) != null && ref.watch(openRouterKeyProvider)!.isNotEmpty;
                return _SettingsRow(
                  icon: Icons.psychology,
                  title: 'API Key',
                  subtitle: hasKey ? 'Configured' : 'Not configured',
                  onTap: () => _showApiKeyDialog(context, ref),
                );
              }),
              Consumer(builder: (context, ref, _) {
                final model = ref.watch(openRouterModelProvider);
                return _SettingsRow(
                  icon: Icons.memory,
                  title: 'AI Model',
                  subtitle: model,
                  onTap: () => _showModelDialog(context, ref),
                );
              }),
              Consumer(builder: (context, ref, _) {
                final mode = ref.watch(themeModeProvider);
                final color = ref.watch(themeColorProvider);
                return _SettingsRow(
                  icon: Icons.palette,
                  title: 'Theme',
                  subtitle: '${mode.name} • ${color.name}',
                  onTap: () => _showThemeDialog(context, ref),
                );
              }),
              _SettingsRow(
                icon: Icons.info_outline,
                title: 'About Mindspace',
                subtitle: 'Version 0.1.0',
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'Mindspace',
                    applicationVersion: '0.1.0',
                    applicationIcon: const Icon(Icons.auto_awesome, color: Color(0xFF9D4EDD), size: 48),
                    children: [
                      const Text('The intelligent workspace for your mind.'),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'ACCOUNT',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              _SettingsRow(
                icon: Icons.logout,
                title: 'Sign Out',
                titleColor: Colors.redAccent,
                iconColor: Colors.redAccent,
                showChevron: false,
                onTap: () => _showSignOutDialog(context, ref),
              ),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  void _showThemeDialog(BuildContext context, WidgetRef ref) {
    final mode = ref.read(themeModeProvider);
    final color = ref.read(themeColorProvider);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF12121A),
          title: const Text('Theme', style: TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MODE',
                  style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ThemeModeOption.values.map((m) {
                    return ChoiceChip(
                      label: Text(m.name.toUpperCase()),
                      selected: mode == m,
                      onSelected: (_) {
                        ref.read(themeModeProvider.notifier).setThemeMode(m);
                        setDialogState(() {});
                      },
                      selectedColor: const Color(0xFF9D4EDD),
                      backgroundColor: const Color(0xFF0A0A0F),
                      labelStyle: TextStyle(
                        color: mode == m ? Colors.white : Colors.white70,
                        fontSize: 12,
                      ),
                      side: const BorderSide(color: Colors.white12),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  'ACCENT COLOR',
                  style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: ThemeColorOption.values.map((c) {
                    final isSelected = color == c;
                    return InkWell(
                      onTap: () {
                        ref.read(themeColorProvider.notifier).setThemeColor(c);
                        setDialogState(() {});
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _accentColor(c),
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.white, width: 3)
                              : Border.all(color: Colors.white24),
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white, size: 20)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done', style: TextStyle(color: Color(0xFF9D4EDD))),
            ),
          ],
        ),
      ),
    );
  }

  Color _accentColor(ThemeColorOption option) {
    switch (option) {
      case ThemeColorOption.purple: return const Color(0xFF9D4EDD);
      case ThemeColorOption.ocean: return const Color(0xFF0077B6);
      case ThemeColorOption.teal: return const Color(0xFF80CBC4);
      case ThemeColorOption.coral: return const Color(0xFFFF7F50);
      case ThemeColorOption.forest: return const Color(0xFF2A9D8F);
    }
  }

  void _showProviderDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF12121A),
        title: const Text('AI Provider', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.route, color: Color(0xFF9D4EDD)),
              title: const Text('OpenRouter', style: TextStyle(color: Colors.white)),
              subtitle: const Text('Use an OpenRouter key (many models)', style: TextStyle(color: Colors.white54)),
              onTap: () {
                ref.read(sharedPreferencesProvider).setString('ai_base_url', 'https://openrouter.ai/api/v1');
                ref.read(aiBaseUrlProvider.notifier).state = 'https://openrouter.ai/api/v1';
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome, color: Color(0xFF9D4EDD)),
              title: const Text('OpenAI', style: TextStyle(color: Colors.white)),
              subtitle: const Text('Use a native OpenAI API key', style: TextStyle(color: Colors.white54)),
              onTap: () {
                ref.read(sharedPreferencesProvider).setString('ai_base_url', 'https://api.openai.com/v1');
                ref.read(aiBaseUrlProvider.notifier).state = 'https://api.openai.com/v1';
                Navigator.pop(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
        ],
      ),
    );
  }

  void _showApiKeyDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: ref.read(openRouterKeyProvider) ?? '');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF12121A),
        title: const Text('OpenRouter API Key', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'sk-or-v1-...',
            hintStyle: TextStyle(color: Colors.white54),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF9D4EDD))),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () {
              final key = controller.text.trim();
              ref.read(sharedPreferencesProvider).setString('openrouter_api_key', key);
              ref.read(openRouterKeyProvider.notifier).state = key;
              Navigator.pop(context);
            },
            child: const Text('Save', style: TextStyle(color: Color(0xFF9D4EDD))),
          ),
        ],
      ),
    );
  }

  void _showModelDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: ref.read(openRouterModelProvider));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF12121A),
        title: const Text('OpenRouter Model', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'e.g., google/gemini-2.5-flash:free',
            hintStyle: TextStyle(color: Colors.white54),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF9D4EDD))),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () {
              final model = controller.text.trim();
              if (model.isNotEmpty) {
                ref.read(sharedPreferencesProvider).setString('openrouter_model', model);
                ref.read(openRouterModelProvider.notifier).state = model;
              }
              Navigator.pop(context);
            },
            child: const Text('Save', style: TextStyle(color: Color(0xFF9D4EDD))),
          ),
        ],
      ),
    );
  }

  void _showSignOutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF12121A),
        title: const Text('Sign Out', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to sign out?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () {
              ref.read(authServiceProvider).signOut();
              Navigator.pop(context);
            },
            child: const Text('Sign Out', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? titleColor;
  final Color? iconColor;
  final bool showChevron;

  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.titleColor,
    this.iconColor,
    this.showChevron = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF12121A),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (iconColor ?? Colors.white).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor ?? Colors.white70, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: titleColor ?? Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (showChevron)
              const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
      ),
    );
  }
}

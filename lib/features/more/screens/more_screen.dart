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
    final user = ref.watch(authStateProvider).valueOrNull;
    final email = user?.email ?? 'Anonymous User';
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 16, 16),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Text(
                      'Settings',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                      radius: 24,
                      child: Icon(Icons.person, color: theme.colorScheme.primary),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          email,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Free Plan',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'SETTINGS',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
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
                    applicationIcon: Icon(Icons.auto_awesome, color: theme.colorScheme.primary, size: 48),
                    children: [
                      const Text('The intelligent workspace for your mind.'),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'ACCOUNT',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              _SettingsRow(
                icon: Icons.logout,
                title: 'Sign Out',
                titleColor: theme.colorScheme.error,
                iconColor: theme.colorScheme.error,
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
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          title: Text('Theme', style: TextStyle(color: theme.colorScheme.onSurface)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MODE',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2),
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
                      selectedColor: theme.colorScheme.primary,
                      backgroundColor: theme.colorScheme.surface,
                      labelStyle: TextStyle(
                        color: mode == m ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
                        fontSize: 12,
                      ),
                      side: BorderSide(color: theme.colorScheme.outlineVariant),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'ACCENT COLOR',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2),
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
                              ? Border.all(color: theme.colorScheme.onSurface, width: 3)
                              : Border.all(color: theme.colorScheme.outlineVariant),
                        ),
                        child: isSelected
                            ? Icon(Icons.check, color: theme.colorScheme.surface, size: 20)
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
              child: Text('Done', style: TextStyle(color: theme.colorScheme.primary)),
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
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        title: Text('AI Provider', style: TextStyle(color: theme.colorScheme.onSurface)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.route, color: theme.colorScheme.primary),
              title: Text('OpenRouter', style: TextStyle(color: theme.colorScheme.onSurface)),
              subtitle: Text('Use an OpenRouter key (many models)', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
              onTap: () {
                ref.read(sharedPreferencesProvider).setString('ai_base_url', 'https://openrouter.ai/api/v1');
                ref.read(aiBaseUrlProvider.notifier).state = 'https://openrouter.ai/api/v1';
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.auto_awesome, color: theme.colorScheme.primary),
              title: Text('OpenAI', style: TextStyle(color: theme.colorScheme.onSurface)),
              subtitle: Text('Use a native OpenAI API key', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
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
            child: Text('Cancel', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }

  void _showApiKeyDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: ref.read(openRouterKeyProvider) ?? '');
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        title: Text('OpenRouter API Key', style: TextStyle(color: theme.colorScheme.onSurface)),
        content: TextField(
          controller: controller,
          style: TextStyle(color: theme.colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: 'sk-or-v1-...',
            hintStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.colorScheme.outlineVariant)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.colorScheme.primary)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () {
              final key = controller.text.trim();
              ref.read(sharedPreferencesProvider).setString('openrouter_api_key', key);
              ref.read(openRouterKeyProvider.notifier).state = key;
              Navigator.pop(context);
            },
            child: Text('Save', style: TextStyle(color: theme.colorScheme.primary)),
          ),
        ],
      ),
    );
  }

  void _showModelDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: ref.read(openRouterModelProvider));
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        title: Text('OpenRouter Model', style: TextStyle(color: theme.colorScheme.onSurface)),
        content: TextField(
          controller: controller,
          style: TextStyle(color: theme.colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: 'e.g., google/gemini-2.5-flash:free',
            hintStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.colorScheme.outlineVariant)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.colorScheme.primary)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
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
            child: Text('Save', style: TextStyle(color: theme.colorScheme.primary)),
          ),
        ],
      ),
    );
  }

  void _showSignOutDialog(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        title: Text('Sign Out', style: TextStyle(color: theme.colorScheme.onSurface)),
        content: Text('Are you sure you want to sign out?', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () {
              ref.read(authServiceProvider).signOut();
              Navigator.pop(context);
            },
            child: Text('Sign Out', style: TextStyle(color: theme.colorScheme.error)),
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
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (iconColor ?? theme.colorScheme.onSurface).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor ?? theme.colorScheme.onSurfaceVariant, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: titleColor ?? theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (showChevron)
              Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

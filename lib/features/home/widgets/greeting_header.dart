import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mindspace/core/utils/date_utils.dart';

class GreetingHeader extends StatelessWidget {
  final String name;
  final String? subtitle;
  final Widget? trailing;
  final int completedToday;
  final int totalToday;

  const GreetingHeader({
    super.key,
    required this.name,
    this.subtitle,
    this.trailing,
    this.completedToday = 0,
    this.totalToday = 0,
  });

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning';
    } else if (hour < 17) {
      return 'Good Afternoon';
    } else {
      return 'Good Evening';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final double progress = totalToday > 0 ? (completedToday / totalToday) : 0.0;
    final int percent = (progress * 100).round();
    
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 8, top: 16, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_getGreeting()}, $name 👋',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppDateUtils.formatDate(DateTime.now()),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (totalToday > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8.0, top: 8.0),
              child: Column(
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 4,
                          backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                          color: progress == 1.0 ? Colors.green : theme.colorScheme.primary,
                        ),
                        Center(
                          child: Text(
                            '$percent%',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$completedToday/$totalToday',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          if (trailing != null) trailing!,
        ],
      ).animate().fade(duration: 400.ms).slideX(begin: -0.05, duration: 400.ms, curve: Curves.easeOutQuad),
    );
  }
}

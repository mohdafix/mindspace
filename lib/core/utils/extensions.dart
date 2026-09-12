import 'package:flutter/material.dart';

extension StringExtensions on String {
  String get capitalize => isEmpty ? '' : '${this[0].toUpperCase()}${substring(1)}';
  String get capitalizeWords => split(' ').map((w) => w.capitalize).join(' ');
}

extension DateTimeExtensions on DateTime {
  bool get isToday {
    final now = DateTime.now();
    return year == now.year && month == now.month && day == now.day;
  }
  bool get isTomorrow {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return year == tomorrow.year && month == tomorrow.month && day == tomorrow.day;
  }
  bool get isPast => isBefore(DateTime.now());
  bool get isOverdue => isPast && !isToday;
}

extension ColorExtensions on Color {
  Color withForegroundAlpha(double alpha) => withValues(alpha: alpha);
}

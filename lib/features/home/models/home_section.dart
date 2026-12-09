import 'package:flutter/material.dart';

/// Orderable sections on the home dashboard.
enum HomeSection {
  todayThree('Focus', Icons.filter_alt_rounded),
  planner('AI Planner', Icons.auto_awesome_outlined),
  mindStatus('Mind status', Icons.psychology_outlined),
  stats('Statistics', Icons.grid_view_rounded),
  bills('Bills', Icons.receipt_long_outlined),
  followUps('Follow Ups', Icons.event_note_outlined);

  const HomeSection(this.label, this.icon);

  final String label;
  final IconData icon;

  /// Focus-first default: the two pinned sections come first, the rest are
  /// grouped into a collapsible "Everything else" area.
  static const List<HomeSection> defaultOrder = HomeSection.values;
}
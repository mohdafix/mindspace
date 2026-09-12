import 'package:flutter/material.dart';

/// Orderable sections on the home dashboard.
enum HomeSection {
  mindStatus('Mind status', Icons.psychology_outlined),
  stats('Statistics', Icons.grid_view_rounded),
  todayThree("Today's 3", Icons.filter_alt_rounded),
  bills('Bills', Icons.receipt_long_outlined),
  planner('AI Planner', Icons.auto_awesome_outlined),
  followUps('Follow Ups', Icons.event_note_outlined);

  const HomeSection(this.label, this.icon);

  final String label;
  final IconData icon;

  static const List<HomeSection> defaultOrder = HomeSection.values;
}
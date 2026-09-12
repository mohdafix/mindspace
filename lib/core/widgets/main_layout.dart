import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/mind/providers/mind_provider.dart';

class MainLayout extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MainLayout({
    super.key,
    required this.navigationShell,
  });

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends ConsumerState<MainLayout> {
  bool _isVisible = true;
  double _scrollAccumulator = 0;
  final double _scrollThreshold = 12;
  GoRouter? _router;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _router = GoRouter.of(context);
      _router?.routerDelegate.addListener(_onRouteChanged);
    });
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  void _onRouteChanged() {
    // Any navigation (push/pop/tab switch) should bring the navbar back so it
    // never stays hidden after leaving and returning to a tab.
    if (mounted && !_isVisible) {
      setState(() {
        _isVisible = true;
      });
    }
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0;
      
      if (notification.metrics.axis != Axis.vertical) return false;

      // Reset accumulator on direction change
      if ((delta > 0 && _scrollAccumulator < 0) || (delta < 0 && _scrollAccumulator > 0)) {
        _scrollAccumulator = 0;
      }
      
      _scrollAccumulator += delta;
      
      if (_scrollAccumulator > _scrollThreshold && _isVisible) {
        setState(() {
          _isVisible = false;
        });
        _scrollAccumulator = 0;
      } else if (_scrollAccumulator < -_scrollThreshold && !_isVisible) {
        setState(() {
          _isVisible = true;
        });
        _scrollAccumulator = 0;
      }
    }
    return false;
  }

  void _onItemTapped(int index) {
    HapticFeedback.selectionClick();
    if (!_isVisible) {
      setState(() {
        _isVisible = true;
      });
    }
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final todayCount = ref.watch(todayTasksProvider).valueOrNull?.length ?? 0;
    final memoryCount = ref.watch(memoriesProvider).valueOrNull?.length ?? 0;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      extendBody: true,
      body: NotificationListener<ScrollNotification>(
        onNotification: _onScrollNotification,
        child: widget.navigationShell,
      ),
      bottomNavigationBar: AnimatedSlide(
        duration: const Duration(milliseconds: 250),
        offset: (_isVisible && !isKeyboardOpen) ? Offset.zero : const Offset(0, 1.5),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  height: 64,
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor.withOpacity(0.7),
                  ),
                  child: NavigationBar(
                    height: 64,
                    elevation: 0,
                    backgroundColor: Colors.transparent,
                    indicatorColor: theme.colorScheme.primary.withOpacity(0.2),
                    selectedIndex: widget.navigationShell.currentIndex,
                    onDestinationSelected: _onItemTapped,
                    destinations: [
                      const NavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home),
                        label: 'Home',
                      ),
                      NavigationDestination(
                        icon: Badge.count(
                          count: todayCount,
                          isLabelVisible: todayCount > 0,
                          child: const Icon(Icons.task_alt_outlined),
                        ),
                        selectedIcon: Badge.count(
                          count: todayCount,
                          isLabelVisible: todayCount > 0,
                          child: const Icon(Icons.task_alt),
                        ),
                        label: 'Tasks',
                      ),
                      const NavigationDestination(
                        icon: Icon(Icons.calendar_month_outlined),
                        selectedIcon: Icon(Icons.calendar_month),
                        label: 'Calendar',
                      ),
                      NavigationDestination(
                        icon: Badge.count(
                          count: memoryCount,
                          isLabelVisible: memoryCount > 0,
                          child: const Icon(Icons.psychology_outlined),
                        ),
                        selectedIcon: Badge.count(
                          count: memoryCount,
                          isLabelVisible: memoryCount > 0,
                          child: const Icon(Icons.psychology),
                        ),
                        label: 'Mind',
                      ),
                      const NavigationDestination(
                        icon: Icon(Icons.more_horiz),
                        selectedIcon: Icon(Icons.more_horiz),
                        label: 'More',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

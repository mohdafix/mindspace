import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

  Widget _buildSidebar(ThemeData theme) {
    return Container(
      width: 80,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          right: BorderSide(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _NavIcon(
            icon: Icons.home_rounded,
            isSelected: widget.navigationShell.currentIndex == 0,
            onTap: () => _onItemTapped(0),
          ),
          const SizedBox(height: 24),
          _NavIcon(
            icon: Icons.folder_open_rounded,
            isSelected: widget.navigationShell.currentIndex == 1,
            onTap: () => _onItemTapped(1),
          ),
          const SizedBox(height: 32),
          GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              context.push('/assistant');
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary,
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 24),
            ),
          ),
          const SizedBox(height: 32),
          _NavIcon(
            icon: Icons.check_circle_outline,
            isSelected: widget.navigationShell.currentIndex == 2,
            onTap: () => _onItemTapped(2),
          ),
          const SizedBox(height: 24),
          _NavIcon(
            icon: Icons.calendar_today_rounded,
            isSelected: widget.navigationShell.currentIndex == 3,
            onTap: () => _onItemTapped(3),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    
    final isWideScreen = size.width >= 800;

    if (isWideScreen) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        resizeToAvoidBottomInset: true,
        body: Row(
          children: [
            _buildSidebar(theme),
            Expanded(
              child: ClipRect(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: widget.navigationShell,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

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
                    color: theme.scaffoldBackgroundColor.withValues(alpha: 0.7),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _NavIcon(
                        icon: Icons.home_rounded,
                        isSelected: widget.navigationShell.currentIndex == 0,
                        onTap: () => _onItemTapped(0),
                      ),
                      _NavIcon(
                        icon: Icons.folder_open_rounded,
                        isSelected: widget.navigationShell.currentIndex == 1,
                        onTap: () => _onItemTapped(1),
                      ),
                      // The central FAB
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          context.push('/assistant');
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.colorScheme.primary,
                            boxShadow: [
                              BoxShadow(
                                color: theme.colorScheme.primary.withValues(alpha: 0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.auto_awesome, color: Colors.white, size: 24),
                        ),
                      ),
                      _NavIcon(
                        icon: Icons.check_circle_outline,
                        isSelected: widget.navigationShell.currentIndex == 2,
                        onTap: () => _onItemTapped(2),
                      ),
                      _NavIcon(
                        icon: Icons.calendar_today_rounded,
                        isSelected: widget.navigationShell.currentIndex == 3,
                        onTap: () => _onItemTapped(3),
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

class _NavIcon extends StatelessWidget {
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavIcon({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isSelected 
        ? theme.colorScheme.primary 
        : theme.colorScheme.onSurface.withValues(alpha: 0.5);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        child: Icon(icon, color: color, size: 26),
      ),
    );
  }
}

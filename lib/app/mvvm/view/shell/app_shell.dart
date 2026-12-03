import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_tokens.dart';
import '../../../config/responsive.dart';
import '../../../custom_widgets/feedback/app_hud.dart';
import '../../../custom_widgets/navigation/app_navigation.dart';
import '../../../services/haptic_service.dart';
import '../../view_model/check/check_flow_view_model.dart';
import '../../view_model/shell/shell_view_model.dart';

/// The four tabs + Scan (spec §4). Phones get the floating pill that hides
/// on scroll; tablets get the rail.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _navVisible = true;

  static const _items = [
    NavSpec(icon: LucideIcons.house, label: 'Home'),
    NavSpec(icon: LucideIcons.smartphone, label: 'Phones'),
    NavSpec(icon: LucideIcons.newspaper, label: 'News'),
    NavSpec(icon: LucideIcons.history, label: 'History'),
  ];

  void _go(int i) {
    HapticService.selection();
    if (i == 3) ref.read(historyBadgeProvider.notifier).clear();
    // Re-tapping the current tab returns it to its first page.
    widget.shell.goBranch(i, initialLocation: i == widget.shell.currentIndex);
    if (!_navVisible) setState(() => _navVisible = true);
  }

  Future<void> _scan() async {
    final imeis = await context.push<List<String>>(AppRoutes.scan);
    if (!mounted || imeis == null || imeis.isEmpty) return;
    final id = await AppHud.run(
      context,
      () => ref.read(checkFlowProvider.notifier).run(imeis),
      label: 'WeBOC se tax la rahe hain…',
    );
    if (mounted && id != null) context.push(AppRoutes.result(id));
  }

  bool _onScroll(UserScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final hide = n.direction == ScrollDirection.reverse && n.metrics.pixels > 40;
    final show = n.direction == ScrollDirection.forward || n.metrics.pixels <= 0;
    if (hide && _navVisible) setState(() => _navVisible = false);
    if (show && !_navVisible) setState(() => _navVisible = true);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final badge = ref.watch(historyBadgeProvider);
    final items = [
      for (var i = 0; i < _items.length; i++)
        NavSpec(icon: _items[i].icon, label: _items[i].label, badge: i == 3 && badge),
    ];
    final index = widget.shell.currentIndex;

    if (!context.isCompact) {
      return Scaffold(
        backgroundColor: p.canvas,
        body: Row(
          children: [
            AppRail(items: items, index: index, onChanged: _go, onScan: _scan),
            Expanded(child: widget.shell),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: p.canvas,
      extendBody: true,
      body: NotificationListener<UserScrollNotification>(onNotification: _onScroll, child: widget.shell),
      bottomNavigationBar: IgnorePointer(
        ignoring: !_navVisible,
        child: AnimatedSlide(
          offset: _navVisible ? Offset.zero : const Offset(0, 1.4),
          duration: Motion.slow,
          curve: Motion.emphasized,
          child: AnimatedOpacity(
            opacity: _navVisible ? 1 : 0,
            duration: Motion.base,
            child: AppNavBar(items: items, index: index, onChanged: _go, onScan: _scan, scanBreathing: index == 0),
          ),
        ),
      ),
    );
  }
}

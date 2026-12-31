import 'dart:async';

import 'package:expense_manager/lock/gate.dart';
import 'package:expense_manager/ui/lock/lock_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Stands above all the pages, sheets and dialogs of [child]. While the app is
/// locked they are still there, with what was typed in them, and nothing sees
/// or reaches them.
class LockGate extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate>
    with WidgetsBindingObserver {
  final _screen = GlobalKey<LockScreenState>();

  /// Whether the pages below have somewhere to go back to.
  bool _canGoBack = false;

  bool get _isLocked => ref.read(gateProvider) == .locked;

  @override
  void initState() {
    super.initState();
    // Before the pages below, which are built after it: the first one that
    // answers takes the way back.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Phones that ask the app what "back" does.
  @override
  Future<bool> didPopRoute() async {
    if (!_isLocked) return false;
    final screen = _screen.currentState;
    if (screen == null || !screen.goBack()) await SystemNavigator.pop();
    return true;
  }

  /// Phones that want to know before: while it is locked, back leaves the app,
  /// and no gesture reaches the pages below.
  bool _onNavigation(NavigationNotification notification) {
    _canGoBack = notification.canHandlePop;
    return _isLocked;
  }

  void _tellPhone(Gate? _, Gate gate) {
    if (WidgetsBinding.instance.lifecycleState == null) return;
    if (gate == .locked || gate == .open) {
      unawaited(
        SystemNavigator.setFrameworkHandlesBack(gate == .open && _canGoBack),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(gateProvider, _tellPhone);
    final isLocked = ref.watch(gateProvider) == .locked;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: isLocked,
          child: ExcludeFocus(
            excluding: isLocked,
            child: TickerMode(
              enabled: !isLocked,
              child: NotificationListener<NavigationNotification>(
                onNotification: _onNavigation,
                child: widget.child,
              ),
            ),
          ),
        ),
        // It has no Navigator: a page below that closes itself late closes
        // nothing of it. And its own messages: none of below is shown on it.
        if (isLocked)
          ScaffoldMessenger(
            child: Overlay.wrap(child: LockScreen(key: _screen)),
          ),
      ],
    );
  }
}

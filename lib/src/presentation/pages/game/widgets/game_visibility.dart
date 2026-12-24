import 'package:flutter/widgets.dart';

/// Tells a game when the player cannot see it: the app is not in front, or a
/// dialog, page or tab covers it. Game clocks must stop then.
mixin GameVisibility<T extends StatefulWidget> on State<T> {
  late final AppLifecycleListener _lifecycle;
  bool _inFront = true;
  bool _uncovered = true;

  bool get gameVisible => _inFront && _uncovered;

  /// Called just before a rebuild, so it only has to change fields.
  void onGameHidden() {}

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        _inFront = state == AppLifecycleState.resumed;
        if (!_inFront) setState(onGameHidden);
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _uncovered =
        (ModalRoute.isCurrentOf(context) ?? true) &&
        TickerMode.valuesOf(context).enabled;
    if (!_uncovered) onGameHidden();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }
}

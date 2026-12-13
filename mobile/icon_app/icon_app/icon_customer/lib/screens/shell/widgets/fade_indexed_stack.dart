import 'package:flutter/material.dart';

import '../../../core/motion.dart';

/// Preserves offstage state via [IndexedStack] while fading and sliding in on switch.
/// Keeps a local AnimationController strictly for purely visual tab transitions.
///
/// Two things it does beyond a plain [IndexedStack]:
///
/// * **It builds a tab the first time you open it, not on launch.** An
///   [IndexedStack] builds every child eagerly, so opening the app used to
///   construct the Store, Market, Repair, Sell and Account screens together
///   and fire all of their first requests at once. A tab that has never been
///   visited renders nothing; once visited it stays mounted, so its scroll
///   position and its state survive every later switch exactly as before.
///
/// * **It tells the offstage tabs they are offstage.** [IndexedStack] paints
///   one child and leaves the rest in the tree with their tickers running, so
///   the Store's banner carousel kept advancing — and the flash-sale countdown
///   kept ticking once a second — while the shopper was reading the
///   Marketplace. Wrapping each child in a [TickerMode] lets anything that
///   animates, or that runs a [Timer] and checks `TickerMode.of`, stand down
///   while it cannot be seen.
class FadeIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const FadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  /// The tabs the user has opened at least once. Only these are built.
  late final Set<int> _seen = {widget.index};

  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1.0,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _ctrl,
    curve: Motion.enter,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.018),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _ctrl, curve: Motion.enter));

  @override
  void didUpdateWidget(FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _seen.add(widget.index);
      if (reducedMotion(context)) {
        _ctrl.value = 1.0;
      } else {
        _ctrl.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: IndexedStack(
          index: widget.index,
          children: [
            for (var i = 0; i < widget.children.length; i++)
              if (_seen.contains(i))
                TickerMode(
                  enabled: i == widget.index,
                  child: widget.children[i],
                )
              else
                // Never opened. Built the first time it is, and kept from then
                // on; an IndexedStack child that is replaced by a real widget
                // keeps nothing, which is exactly right for one that was never
                // there.
                const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }
}

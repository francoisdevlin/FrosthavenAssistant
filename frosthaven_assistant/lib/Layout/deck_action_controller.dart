import 'package:flutter/material.dart';
import 'package:frosthaven_assistant/Resource/scaling.dart';

import '../Resource/state/game_state.dart';
import '../services/service_locator.dart';
import 'deck_action.dart';
import 'deck_action_menu.dart';
import 'view_models/health_wheel_controller_view_model.dart';

/// Wraps a modifier deck's draw pile with a long-press gesture that opens a
/// [DeckActionMenu] popup anchored above it: tap an icon to execute the
/// action, tap anywhere else to dismiss. Tap-to-draw on the wrapped child is
/// unaffected.
class DeckActionController extends StatefulWidget {
  const DeckActionController(
      {super.key, required this.name, required this.child, this.gameState});

  final String name;
  final Widget child;
  final GameState? gameState;

  @override
  DeckActionControllerState createState() => DeckActionControllerState();
}

class DeckActionControllerState extends State<DeckActionController> {
  static const double _kMenuYMargin = 8.0;
  static const int _kCenterDivisor = 2;

  OverlayEntry? menuEntry;
  HealthWheelControllerViewModel? _vmInstance;
  HealthWheelControllerViewModel get _vm => _vmInstance ??=
      HealthWheelControllerViewModel(gameState: widget.gameState);

  @override
  void dispose() {
    super.dispose();
    hideMenu();
  }

  void hideMenu() {
    if (menuEntry?.mounted == true) {
      menuEntry?.remove();
      menuEntry?.dispose();
      menuEntry = null;
      _vm.triggerListUpdate();
    }
  }

  void showMenu(double scale, BuildContext context) {
    final bounds = context.globalPaintBounds;
    double dx = 0;
    double dy = 0;
    if (bounds != null) {
      dx = bounds.topCenter.dx -
          DeckActionMenu.width *
              scale /
              DeckActionControllerState._kCenterDivisor;
      dy = bounds.topCenter.dy -
          (DeckActionMenu.height + DeckActionControllerState._kMenuYMargin) *
              scale;
    }
    final menu = DeckActionMenu(onSelected: (action) {
      hideMenu();
      executeDeckAction(
          action, widget.name, widget.gameState ?? getIt<GameState>());
    });

    final overlayEntry = OverlayEntry(
        builder: (context) => Stack(children: [
              //tap anywhere outside the menu to dismiss without acting
              Positioned.fill(
                  child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: hideMenu,
                      child: const SizedBox())),
              Positioned(
                  left: dx,
                  top: dy,
                  width: DeckActionMenu.width * scale,
                  height: DeckActionMenu.height * scale,
                  child: Material(color: Colors.transparent, child: menu)),
            ]));
    final overlay = Overlay.of(context);
    menuEntry = overlayEntry;
    overlay.insert(overlayEntry);
  }

  @override
  Widget build(BuildContext context) {
    double scale = getScaleByReference(context);

    return GestureDetector(
        onLongPress: () {
          hideMenu();
          showMenu(scale, context);
        },
        child: widget.child);
  }
}

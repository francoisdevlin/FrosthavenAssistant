import 'package:flutter/material.dart';
import 'package:frosthaven_assistant/Layout/select_deck_action.dart';
import 'package:frosthaven_assistant/Resource/scaling.dart';

import '../Resource/state/game_state.dart';
import '../services/service_locator.dart';
import 'deck_action.dart';
import 'deck_action_menu.dart';
import 'view_models/health_wheel_controller_view_model.dart';

/// Wraps a modifier deck's draw pile with the deck action gestures, gated by
/// the feature toggles in deck_action.dart:
/// - horizontal drag opens a [SelectDeckAction] overlay: the icon strip slides
///   with the drag and the icon over the draw pile is selected; release
///   executes it (mirrors [HealthWheelController]);
/// - long-press opens a [DeckActionMenu] popup: tap an icon to execute, tap
///   anywhere else to dismiss.
/// Tap-to-draw on the wrapped child is unaffected.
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
  static const double _kOverlayXOffset = 100.0;
  static const double _kOverlayYOffset = 40.0;
  static const double _kOverlayWidth = 200.0;
  static const double _kOverlayHeight = 50.0;
  static const double _kMenuYMargin = 8.0;
  static const int _kCenterDivisor = 2;

  OverlayEntry? entry;
  OverlayEntry? menuEntry;
  HealthWheelControllerViewModel? _vmInstance;
  HealthWheelControllerViewModel get _vm => _vmInstance ??=
      HealthWheelControllerViewModel(gameState: widget.gameState);

  final wheelDelta = ValueNotifier<double>(0);

  @override
  void dispose() {
    super.dispose();
    hideOverlay();
    hideMenu();
  }

  void hideOverlay() {
    if (entry?.mounted == true) {
      entry?.remove();
      entry?.dispose();
      entry = null;
      _vm.triggerListUpdate();
    }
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

  void showOverlay(double scale, BuildContext context) {
    final bounds = context.globalPaintBounds;
    double dx = 0;
    double dy = 0;
    if (bounds != null) {
      dx = bounds.topCenter.dx -
          DeckActionControllerState._kOverlayXOffset * scale;
      dy = bounds.topCenter.dy -
          DeckActionControllerState._kOverlayYOffset * scale;
    }
    final selectDeckAction = SelectDeckAction(
        key: UniqueKey(),
        deckName: widget.name,
        delta: wheelDelta,
        gameState: widget.gameState);

    final overlayEntry = OverlayEntry(
        builder: (context) => Positioned(
            left: dx,
            top: dy,
            width: DeckActionControllerState._kOverlayWidth * scale,
            height: DeckActionControllerState._kOverlayHeight * scale,
            child:
                Material(color: Colors.transparent, child: selectDeckAction)));
    final overlay = Overlay.of(context);
    entry = overlayEntry;
    overlay.insert(overlayEntry);
  }

  @override
  Widget build(BuildContext context) {
    double scale = getScaleByReference(context);

    return GestureDetector(
        onHorizontalDragStart: !kDeckActionWheelEnabled
            ? null
            : (details) {
                hideOverlay();
                hideMenu();
                wheelDelta.value = 0;
                showOverlay(scale, context);
              },
        onHorizontalDragCancel: !kDeckActionWheelEnabled
            ? null
            : () {
                hideOverlay();
              },
        onHorizontalDragUpdate: !kDeckActionWheelEnabled
            ? null
            : (DragUpdateDetails details) {
                //accumulated total (not the per-event delta the health wheel
                //sends): replaying the same value on an unrelated rebuild is
                //then harmless
                wheelDelta.value = wheelDelta.value + details.delta.dx;
              },
        onHorizontalDragEnd: !kDeckActionWheelEnabled
            ? null
            : (details) {
                //close overlay: SelectDeckAction executes the selected action
                //on deactivate
                hideOverlay();
              },
        onLongPress: !kDeckActionLongPressMenuEnabled
            ? null
            : () {
                hideOverlay();
                hideMenu();
                showMenu(scale, context);
              },
        child: widget.child);
  }
}

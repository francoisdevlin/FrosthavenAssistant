import 'package:flutter/material.dart';
import 'package:frosthaven_assistant/Layout/select_deck_action.dart';
import 'package:frosthaven_assistant/Resource/scaling.dart';

import '../Resource/state/game_state.dart';
import 'view_models/health_wheel_controller_view_model.dart';

/// Wraps a modifier deck's draw pile with a horizontal drag gesture that opens
/// a [SelectDeckAction] overlay: drag right to select shuffle / bless / curse,
/// release to execute. Tap-to-draw on the wrapped child is unaffected.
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
  static const double _kOverlayYMargin = 8.0;
  static const int _kCenterDivisor = 2;

  OverlayEntry? entry;
  HealthWheelControllerViewModel? _vmInstance;
  HealthWheelControllerViewModel get _vm => _vmInstance ??=
      HealthWheelControllerViewModel(gameState: widget.gameState);

  final dragDistance = ValueNotifier<double>(0);

  @override
  void dispose() {
    super.dispose();
    hideOverlay();
  }

  void hideOverlay() {
    if (entry?.mounted == true) {
      entry?.remove();
      entry?.dispose();
      entry = null;
      _vm.triggerListUpdate();
    }
  }

  void showOverlay(double scale, BuildContext context) {
    final bounds = context.globalPaintBounds;
    double dx = 0;
    double dy = 0;
    if (bounds != null) {
      dx = bounds.topCenter.dx -
          SelectDeckAction.width *
              scale /
              DeckActionControllerState._kCenterDivisor;
      dy = bounds.topCenter.dy -
          (SelectDeckAction.height + DeckActionControllerState._kOverlayYMargin) *
              scale;
    }
    final selectDeckAction = SelectDeckAction(
        key: UniqueKey(),
        deckName: widget.name,
        delta: dragDistance,
        gameState: widget.gameState);

    final overlayEntry = OverlayEntry(
        builder: (context) => Positioned(
            left: dx,
            top: dy,
            width: SelectDeckAction.width * scale,
            height: SelectDeckAction.height * scale,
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
        onHorizontalDragStart: (details) {
          hideOverlay();
          dragDistance.value = 0;
          showOverlay(scale, context);
        },
        onHorizontalDragCancel: () {
          hideOverlay();
        },
        onHorizontalDragUpdate: (DragUpdateDetails details) {
          dragDistance.value = dragDistance.value + details.delta.dx;
        },
        onHorizontalDragEnd: (details) {
          //close overlay: SelectDeckAction executes the selected action on deactivate
          hideOverlay();
        },
        child: widget.child);
  }
}

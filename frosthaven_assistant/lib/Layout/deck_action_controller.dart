import 'package:flutter/material.dart';
import 'package:frosthaven_assistant/Layout/select_deck_action.dart';
import 'package:frosthaven_assistant/Resource/scaling.dart';

import '../Resource/state/game_state.dart';
import 'view_models/health_wheel_controller_view_model.dart';

/// Wraps a modifier deck's draw pile with a horizontal drag gesture that opens
/// a [SelectDeckAction] overlay: the icon strip slides with the drag and the
/// icon over the draw pile is selected; release executes it. Mirrors
/// [HealthWheelController]. Tap-to-draw on the wrapped child is unaffected.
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

  OverlayEntry? entry;
  HealthWheelControllerViewModel? _vmInstance;
  HealthWheelControllerViewModel get _vm => _vmInstance ??=
      HealthWheelControllerViewModel(gameState: widget.gameState);

  final wheelDelta = ValueNotifier<double>(0);
  final wheelTimeDelta = ValueNotifier<int>(0);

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
          DeckActionControllerState._kOverlayXOffset * scale;
      dy = bounds.topCenter.dy -
          DeckActionControllerState._kOverlayYOffset * scale;
    }
    final selectDeckAction = SelectDeckAction(
        key: UniqueKey(),
        deckName: widget.name,
        delta: wheelDelta,
        time: wheelTimeDelta,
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
    int? lastTimeStamp;

    return GestureDetector(
        onHorizontalDragStart: (details) {
          hideOverlay();
          wheelDelta.value = 0;
          wheelTimeDelta.value = 0;
          showOverlay(scale, context);
        },
        onHorizontalDragCancel: () {
          hideOverlay();
        },
        onHorizontalDragUpdate: (DragUpdateDetails details) {
          int timeDiff = 0;
          final lastTime = lastTimeStamp;
          if (lastTime != null) {
            final timeStamp = details.sourceTimeStamp;
            if (timeStamp != null) {
              timeDiff = timeStamp.inMicroseconds - lastTime;
            }
          }

          wheelTimeDelta.value = timeDiff;
          //accumulated total (not the per-event delta the health wheel sends):
          //replaying the same value on an unrelated rebuild is then harmless
          wheelDelta.value = wheelDelta.value + details.delta.dx;

          lastTimeStamp = details.sourceTimeStamp?.inMicroseconds;
        },
        onHorizontalDragEnd: (details) {
          //close overlay: SelectDeckAction executes the selected action on deactivate
          hideOverlay();
        },
        child: widget.child);
  }
}

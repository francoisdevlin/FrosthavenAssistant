import 'package:flutter/material.dart';
import 'package:frosthaven_assistant/Resource/state/game_state.dart';

import '../Resource/scaling.dart';
import '../Resource/ui_utils.dart';
import '../services/service_locator.dart';
import 'deck_action.dart';

/// Icon wheel shown while drag-selecting an action on a modifier deck.
/// Mirrors [SelectHealthWheel]: the strip of icons slides 1:1 with the
/// pointer and the icon over the draw pile (the wheel center) is selected.
/// Dragging right walks none -> shuffle -> bless -> curse; releasing executes
/// the selected action, and releasing on the empty slot does nothing.
class SelectDeckAction extends StatefulWidget {
  final String deckName;
  final ValueNotifier<double> delta;
  final GameState? gameState;

  const SelectDeckAction(
      {super.key,
      required this.deckName,
      required this.delta,
      this.gameState});

  @override
  SelectDeckActionState createState() => SelectDeckActionState();
}

class SelectDeckActionState extends State<SelectDeckAction> {
  static const double _kWheelWidth = 140.0;
  static const double _kWheelHeight = 10.0;
  static const double _kIconSizeSelected = 34.0;
  static const double _kIconSizeUnselected = 22.0;
  static const double _kSlotSizeSelected = 44.0;
  static const double _kSlotSizeUnselected = 36.0;

  // Wheel order: dragging right lowers the scroll offset, so the actions sit
  // below the initial "none" item and arrive at the center one by one.
  static const List<DeckAction?> _kItems = [
    DeckAction.curse,
    DeckAction.bless,
    DeckAction.shuffle,
    null,
  ];

  int selected = _kItems.length - 1;
  FixedExtentScrollController? scrollController;
  late final GameState _gameState;
  final double itemExtent = 48;

  @override
  void initState() {
    super.initState();
    _gameState = widget.gameState ?? getIt<GameState>();
    scrollController = FixedExtentScrollController(initialItem: selected);
    // Scroll from the drag notifier, not from build: jumpTo fires
    // onSelectedItemChanged synchronously, which may not setState during build.
    widget.delta.addListener(_onDragged);
  }

  @override
  void dispose() {
    widget.delta.removeListener(_onDragged);
    super.dispose();
  }

  @override
  void deactivate() {
    super.deactivate();
    end();
  }

  void _onDragged() {
    if (!mounted) return;
    scrollTheWheel(widget.delta.value, getScaleByReference(context));
  }

  /// Executes the selected action, if any. Called when the overlay is removed
  /// on drag end.
  void end() {
    if (selected < 0 || selected >= _kItems.length) {
      return;
    }
    final action = _kItems[selected];
    if (action == null) {
      return;
    }
    executeDeckAction(action, widget.deckName, _gameState);
    selected = _kItems.length - 1;
  }

  void scrollTheWheel(double totalDelta, double scale) {
    final sc = scrollController;
    if (sc == null || !sc.hasClients) return;
    final double initialPosition = sc.initialItem * itemExtent * scale;
    // 1:1 with the pointer: jump straight to the offset the total drag
    // distance dictates. No time-based animation — the pointer is the
    // animation, and animateTo here lags the strip behind it.
    double target = initialPosition - totalDelta;
    //don't go over limit/don't account for extra drag at end of range
    final double maxOffset = itemExtent * scale * (_kItems.length - 1);
    if (target > maxOffset) {
      target = maxOffset;
    }
    if (target < 0) {
      target = 0;
    }
    sc.jumpTo(target);
  }

  Widget _buildItemContent(int index, bool isSelected, double scale) {
    final double iconSize = (isSelected
            ? SelectDeckActionState._kIconSizeSelected
            : SelectDeckActionState._kIconSizeUnselected) *
        scale;
    final action = _kItems[index];
    if (action == null) {
      return Icon(Icons.close,
          color: Colors.white70,
          size: iconSize,
          shadows: const [Shadow(color: Colors.black87, blurRadius: 2)]);
    }
    return SizedBox(
        width: iconSize,
        height: iconSize,
        child: Image.asset(
          deckActionIcons[action] ?? "",
          fit: BoxFit.contain,
        ));
  }

  @override
  Widget build(BuildContext context) {
    double scale = getScaleByReference(context);

    return RotatedBox(
        quarterTurns: -1,
        child: Container(
            decoration: BoxDecoration(
              boxShadow: [cardBoxShadow(scale)],
            ),
            width: SelectDeckActionState._kWheelWidth,
            height: SelectDeckActionState._kWheelHeight,
            child: ListWheelScrollView(
                physics: const NeverScrollableScrollPhysics(),
                //force android scrolling...
                renderChildrenOutsideViewport: true,
                clipBehavior: Clip.none,
                onSelectedItemChanged: (x) {
                  setState(() {
                    selected = x;
                  });
                },
                controller: scrollController,
                itemExtent: itemExtent * scale,
                children: List.generate(
                  _kItems.length,
                  (x) => RotatedBox(
                      quarterTurns: 1,
                      child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: (x == selected
                                  ? SelectDeckActionState._kSlotSizeSelected
                                  : SelectDeckActionState._kSlotSizeUnselected) *
                              scale,
                          height: (x == selected
                                  ? SelectDeckActionState._kSlotSizeSelected
                                  : SelectDeckActionState._kSlotSizeUnselected) *
                              scale,
                          alignment: Alignment.center,
                          child: _buildItemContent(x, x == selected, scale))),
                ))));
  }
}

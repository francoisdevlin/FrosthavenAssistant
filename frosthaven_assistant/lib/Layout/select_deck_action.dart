import 'dart:math';

import 'package:flutter/material.dart';
import 'package:frosthaven_assistant/Resource/commands/change_stat_commands/change_bless_command.dart';
import 'package:frosthaven_assistant/Resource/commands/change_stat_commands/change_curse_command.dart';
import 'package:frosthaven_assistant/Resource/commands/shuffle_modifier_deck_command.dart';
import 'package:frosthaven_assistant/Resource/state/game_state.dart';
import 'package:frosthaven_assistant/l10n/app_localizations.dart';

import '../Resource/game_methods.dart';
import '../Resource/scaling.dart';
import '../Resource/ui_utils.dart';
import '../services/service_locator.dart';

enum DeckAction { shuffle, bless, curse }

/// Overlay shown while drag-selecting an action on a modifier deck. The drag
/// distance streamed through [delta] moves the selection from left to right:
/// none -> shuffle -> bless -> curse. Releasing executes the selected action;
/// releasing inside the dead zone (or after dragging back left) does nothing.
class SelectDeckAction extends StatefulWidget {
  static const double width = 170.0;
  static const double height = 66.0;

  final String deckName;
  final ValueNotifier<double> delta;
  final GameState? gameState;

  const SelectDeckAction(
      {super.key, required this.deckName, required this.delta, this.gameState});

  @override
  SelectDeckActionState createState() => SelectDeckActionState();
}

class SelectDeckActionState extends State<SelectDeckAction> {
  static const double _kDeadZone = 25.0;
  static const double _kStep = 55.0;
  static const int _kMaxBlessCurse = 10;
  static const double _kIconSizeSelected = 34.0;
  static const double _kIconSizeUnselected = 26.0;
  static const double _kIconSlotWidth = 46.0;
  static const double _kLabelFontSize = 12.0;
  static const double _kBackgroundRadius = 8.0;
  static const int _kTransparentBlack = 0xD0000000;
  static const double _kShadowOffset = 0.4;

  static const List<DeckAction> _kActions = [
    DeckAction.shuffle,
    DeckAction.bless,
    DeckAction.curse,
  ];
  static const Map<DeckAction, String> _kIcons = {
    DeckAction.shuffle: "assets/images/abilities/shuffle.png",
    DeckAction.bless: "assets/images/abilities/bless.png",
    DeckAction.curse: "assets/images/abilities/curse.png",
  };

  late final GameState _gameState;

  int _selected = -1;

  @override
  void initState() {
    super.initState();
    _gameState = widget.gameState ?? getIt<GameState>();
  }

  @override
  void deactivate() {
    super.deactivate();
    end();
  }

  /// Executes the selected action, if any. Called when the overlay is removed
  /// on drag end.
  void end() {
    if (_selected < 0 || _selected >= _kActions.length) {
      return;
    }
    final deck = GameMethods.getModifierDeck(widget.deckName, _gameState);
    switch (_kActions[_selected]) {
      case DeckAction.shuffle:
        _gameState.action(
            ShuffleModifierDeckCommand(widget.deckName, gameState: _gameState));
        break;
      case DeckAction.bless:
        if (deck.getRemovable("bless").value < _kMaxBlessCurse) {
          _gameState.action(ChangeBlessCommand.deck(deck, gameState: _gameState)
            ..setChange(1));
        }
        break;
      case DeckAction.curse:
        if (deck.getRemovable("curse").value < _kMaxBlessCurse) {
          _gameState.action(ChangeCurseCommand.deck(deck, gameState: _gameState)
            ..setChange(1));
        }
        break;
    }
    _selected = -1;
  }

  int _indexForDelta(double dragDistance) {
    if (dragDistance < _kDeadZone) {
      return -1;
    }
    final index = (dragDistance - _kDeadZone) ~/ _kStep;
    return min(index, _kActions.length - 1);
  }

  String _labelFor(BuildContext context, int index) {
    if (index < 0 || index >= _kActions.length) {
      return "";
    }
    final l10n = AppLocalizations.of(context);
    if (l10n == null) {
      return "";
    }
    switch (_kActions[index]) {
      case DeckAction.shuffle:
        return l10n.deckActionShuffle;
      case DeckAction.bless:
        return l10n.cmdAddBless;
      case DeckAction.curse:
        return l10n.cmdAddCurse;
    }
  }

  Widget _buildActionIcon(int index, double scale) {
    final bool isSelected = index == _selected;
    final double iconSize = (isSelected
            ? SelectDeckActionState._kIconSizeSelected
            : SelectDeckActionState._kIconSizeUnselected) *
        scale;
    return SizedBox(
        width: SelectDeckActionState._kIconSlotWidth * scale,
        child: Center(
            child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                width: iconSize,
                height: iconSize,
                child: Image.asset(
                  _kIcons[_kActions[index]] ?? "",
                  fit: BoxFit.contain,
                ))));
  }

  @override
  Widget build(BuildContext context) {
    double scale = getScaleByReference(context);

    return ValueListenableBuilder<double>(
        valueListenable: widget.delta,
        builder: (context, dragDistance, child) {
          //selection thresholds are intentionally not scaled: the finger travel
          //to pick an action stays the same at any UI scale
          final int newSelected = _indexForDelta(dragDistance);
          if (newSelected != _selected) {
            _selected = newSelected;
          }
          final shadow = Shadow(
            offset: Offset(_kShadowOffset * scale, _kShadowOffset * scale),
            color: Colors.black87,
            blurRadius: 1 * scale,
          );

          return Container(
              decoration: BoxDecoration(
                color: const Color(SelectDeckActionState._kTransparentBlack),
                borderRadius: BorderRadius.circular(
                    SelectDeckActionState._kBackgroundRadius * scale),
                boxShadow: [cardBoxShadow(scale)],
              ),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_kActions.length,
                            (index) => _buildActionIcon(index, scale))),
                    Text(
                      _labelFor(context, _selected),
                      maxLines: 1,
                      style: TextStyle(
                          height: 1,
                          color: Colors.white,
                          fontSize:
                              SelectDeckActionState._kLabelFontSize * scale,
                          shadows: [shadow]),
                    ),
                  ]));
        });
  }
}

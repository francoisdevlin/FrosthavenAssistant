import 'package:frosthaven_assistant/Resource/commands/amd_add_minus_one_command.dart';
import 'package:frosthaven_assistant/Resource/commands/change_stat_commands/change_bless_command.dart';
import 'package:frosthaven_assistant/Resource/commands/change_stat_commands/change_curse_command.dart';
import 'package:frosthaven_assistant/Resource/commands/shuffle_modifier_deck_command.dart';
import 'package:frosthaven_assistant/Resource/state/game_state.dart';

import '../Resource/game_methods.dart';

enum DeckAction { shuffle, bless, curse, minus1 }

const Map<DeckAction, String> deckActionIcons = {
  DeckAction.shuffle: "assets/images/abilities/shuffle.png",
  DeckAction.bless: "assets/images/abilities/bless.png",
  DeckAction.curse: "assets/images/abilities/curse.png",
  DeckAction.minus1: "assets/images/attack/minus1.png",
};

const int _kMaxBlessCurse = 10;

/// Executes [action] on the modifier deck [deckName] resolves to. Bless and
/// curse are capped, matching the deck menu's counters; -1 cards are
/// uncapped, matching the deck menu's add button.
void executeDeckAction(
    DeckAction action, String deckName, GameState gameState) {
  final deck = GameMethods.getModifierDeck(deckName, gameState);
  switch (action) {
    case DeckAction.shuffle:
      gameState
          .action(ShuffleModifierDeckCommand(deckName, gameState: gameState));
      break;
    case DeckAction.bless:
      if (deck.getRemovable("bless").value < _kMaxBlessCurse) {
        gameState.action(
            ChangeBlessCommand.deck(deck, gameState: gameState)..setChange(1));
      }
      break;
    case DeckAction.curse:
      if (deck.getRemovable("curse").value < _kMaxBlessCurse) {
        gameState.action(
            ChangeCurseCommand.deck(deck, gameState: gameState)..setChange(1));
      }
      break;
    case DeckAction.minus1:
      gameState.action(AmdAddMinusOneCommand(deckName, gameState: gameState));
      break;
  }
}

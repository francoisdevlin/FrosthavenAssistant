import 'package:flutter_test/flutter_test.dart';
import 'package:frosthaven_assistant/Resource/commands/change_stat_commands/change_bless_command.dart';
import 'package:frosthaven_assistant/Resource/commands/change_stat_commands/change_curse_command.dart';
import 'package:frosthaven_assistant/Resource/commands/draw_modifier_card_command.dart';
import 'package:frosthaven_assistant/Resource/commands/shuffle_modifier_deck_command.dart';
import 'package:frosthaven_assistant/Resource/state/game_state.dart';
import 'package:frosthaven_assistant/services/service_locator.dart';

import 'test_helpers.dart';

void main() {
  setUpAll(() async {
    await setUpGame();
  });

  group('ShuffleModifierDeckCommand', () {
    test('shuffles the discard pile back into the draw pile', () {
      final deck = getIt<GameState>().modifierDeck;
      final totalBefore = deck.drawPileSize + deck.discardPileSize;

      DrawModifierCardCommand('', gameState: getIt<GameState>()).execute();
      DrawModifierCardCommand('', gameState: getIt<GameState>()).execute();
      DrawModifierCardCommand('', gameState: getIt<GameState>()).execute();
      expect(deck.discardPileSize, 3);

      ShuffleModifierDeckCommand('', gameState: getIt<GameState>()).execute();

      expect(deck.discardPileSize, 0);
      expect(deck.drawPileSize, totalBefore);
      checkSaveState();
    });

    test('drawn bless and curse cards are removed, not shuffled back in', () {
      final deck = getIt<GameState>().modifierDeck;
      ShuffleModifierDeckCommand('', gameState: getIt<GameState>()).execute();
      final baseSize = deck.drawPileSize;

      ChangeBlessCommand.deck(deck, gameState: getIt<GameState>())
        ..setChange(1)
        ..execute();
      ChangeCurseCommand.deck(deck, gameState: getIt<GameState>())
        ..setChange(1)
        ..execute();
      expect(deck.drawPileSize, baseSize + 2);
      expect(deck.getRemovable("bless").value, 1);
      expect(deck.getRemovable("curse").value, 1);

      final drawCount = deck.drawPileSize;
      for (int i = 0; i < drawCount; i++) {
        DrawModifierCardCommand('', gameState: getIt<GameState>()).execute();
      }

      //per the Frosthaven rules the drawn bless/curse are out of play
      expect(deck.getRemovable("bless").value, 0);
      expect(deck.getRemovable("curse").value, 0);

      ShuffleModifierDeckCommand('', gameState: getIt<GameState>()).execute();

      expect(deck.discardPileSize, 0);
      expect(deck.drawPileSize, baseSize);
      final gfxList = deck.drawPileContents.map((card) => card.gfx).toList();
      expect(gfxList.contains("bless"), false);
      expect(gfxList.contains("curse"), false);
      checkSaveState();
    });

    test('describe with empty name returns monster string', () {
      final command =
          ShuffleModifierDeckCommand('', gameState: getIt<GameState>());
      expect(command.describe(), 'Shuffle monster modifier deck');
    });

    test('describe with non-empty name includes name', () {
      final command =
          ShuffleModifierDeckCommand('allies', gameState: getIt<GameState>());
      expect(command.describe(), 'Shuffle allies modifier deck');
    });
  });
}

// ignore_for_file: no-magic-number

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frosthaven_assistant/Layout/ModifierDeckWidget/modifier_deck_widget.dart';
import 'package:frosthaven_assistant/Layout/deck_action_controller.dart';
import 'package:frosthaven_assistant/Layout/deck_action_menu.dart';
import 'package:frosthaven_assistant/Resource/commands/draw_modifier_card_command.dart';
import 'package:frosthaven_assistant/Resource/game_methods.dart';
import 'package:frosthaven_assistant/Resource/settings.dart';
import 'package:frosthaven_assistant/Resource/state/game_state.dart';
import 'package:frosthaven_assistant/l10n/app_localizations.dart';
import 'package:frosthaven_assistant/services/service_locator.dart';

import '../command/test_helpers.dart';

void main() {
  setUpAll(() async {
    await setUpGame();
  });

  setUp(() {
    getIt<GameState>().clearList();
    getIt<Settings>().enableDeckActionMenu.value = true;
  });

  // '' resolves to the monster modifier deck in GameMethods.getModifierDeck
  const monsterDeckName = '';

  Future<void> pumpWidget(WidgetTester tester, String name) async {
    final originalOnError = FlutterError.onError;
    addTearDown(() => FlutterError.onError = originalOnError);
    FlutterError.onError = ignoreOverflowErrors;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        home: Scaffold(
          body: Center(child: ModifierDeckWidget(name: name)),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    FlutterError.onError = originalOnError;
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.longPress(find.byType(DeckActionController));
    await tester.pump();
  }

  group('DeckActionController', () {
    testWidgets('long-press opens the action menu', (
      WidgetTester tester,
    ) async {
      await pumpWidget(tester, monsterDeckName);
      await openMenu(tester);
      expect(find.byType(DeckActionMenu), findsOneWidget);
    });

    testWidgets('tapping outside dismisses the menu without acting', (
      WidgetTester tester,
    ) async {
      final deck = GameMethods.getModifierDeck(
        monsterDeckName,
        getIt<GameState>(),
      );
      final blessBefore = deck.getRemovable("bless").value;
      final discardBefore = deck.discardPileSize;

      await pumpWidget(tester, monsterDeckName);
      await openMenu(tester);
      await tester.tapAt(const Offset(5, 5));
      await tester.pump();

      expect(find.byType(DeckActionMenu), findsNothing);
      expect(deck.getRemovable("bless").value, blessBefore);
      expect(deck.discardPileSize, discardBefore);
    });

    testWidgets('tapping the bless icon adds a bless and closes the menu', (
      WidgetTester tester,
    ) async {
      final deck = GameMethods.getModifierDeck(
        monsterDeckName,
        getIt<GameState>(),
      );
      final blessBefore = deck.getRemovable("bless").value;

      await pumpWidget(tester, monsterDeckName);
      await openMenu(tester);
      await tester.tap(find.byKey(const Key('deckAction-bless')));
      await tester.pump();

      expect(deck.getRemovable("bless").value, blessBefore + 1);
      expect(find.byType(DeckActionMenu), findsNothing);
    });

    testWidgets('tapping the curse icon adds a curse', (
      WidgetTester tester,
    ) async {
      final deck = GameMethods.getModifierDeck(
        monsterDeckName,
        getIt<GameState>(),
      );
      final curseBefore = deck.getRemovable("curse").value;

      await pumpWidget(tester, monsterDeckName);
      await openMenu(tester);
      await tester.tap(find.byKey(const Key('deckAction-curse')));
      await tester.pump();

      expect(deck.getRemovable("curse").value, curseBefore + 1);
    });

    testWidgets('tapping the shuffle icon folds the discard back in', (
      WidgetTester tester,
    ) async {
      final deck = GameMethods.getModifierDeck(
        monsterDeckName,
        getIt<GameState>(),
      );
      getIt<GameState>().action(
        DrawModifierCardCommand(monsterDeckName, gameState: getIt<GameState>()),
      );
      expect(deck.discardPileSize, greaterThan(0));

      await pumpWidget(tester, monsterDeckName);
      await openMenu(tester);
      await tester.tap(find.byKey(const Key('deckAction-shuffle')));
      await tester.pump();

      expect(deck.discardPileSize, 0);
    });

    testWidgets('tapping the -1 icon adds a -1 card to the draw pile', (
      WidgetTester tester,
    ) async {
      final deck = GameMethods.getModifierDeck(
        monsterDeckName,
        getIt<GameState>(),
      );
      final minusOnesBefore = deck.addedMinusOnes.value;
      final drawPileBefore = deck.drawPileSize;

      await pumpWidget(tester, monsterDeckName);
      await openMenu(tester);
      await tester.tap(find.byKey(const Key('deckAction-minus1')));
      await tester.pump();

      expect(deck.addedMinusOnes.value, minusOnesBefore + 1);
      expect(deck.drawPileSize, drawPileBefore + 1);
    });

    testWidgets('controller is absent when the setting is disabled', (
      WidgetTester tester,
    ) async {
      getIt<Settings>().enableDeckActionMenu.value = false;

      await pumpWidget(tester, monsterDeckName);
      expect(find.byType(DeckActionController), findsNothing);
    });
  });
}

// ignore_for_file: no-magic-number

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frosthaven_assistant/Layout/ModifierDeckWidget/modifier_deck_widget.dart';
import 'package:frosthaven_assistant/Layout/deck_action_controller.dart';
import 'package:frosthaven_assistant/Layout/deck_action_menu.dart';
import 'package:frosthaven_assistant/Layout/select_deck_action.dart';
import 'package:frosthaven_assistant/Resource/commands/draw_modifier_card_command.dart';
import 'package:frosthaven_assistant/Resource/game_methods.dart';
import 'package:frosthaven_assistant/Resource/scaling.dart';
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
    getIt<Settings>().enableDeckActionDrag.value = true;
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

  /// One wheel item's width in px: the drag distance that moves the selection
  /// by one action.
  double itemExtent(WidgetTester tester) {
    final context = tester.element(find.byType(ModifierDeckWidget));
    return 48 * getScaleByReference(context);
  }

  /// Starts a horizontal drag on the draw pile, moves [distance] px past the
  /// touch slop, and returns the gesture without releasing it.
  Future<TestGesture> dragOnDrawPile(
      WidgetTester tester, double distance) async {
    final center = tester.getCenter(find.byType(DeckActionController));
    final gesture = await tester.startGesture(center);
    // consume the touch slop so the horizontal drag is accepted
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    await gesture.moveBy(Offset(distance, 0));
    await tester.pump();
    return gesture;
  }

  group('DeckActionController', () {
    testWidgets('drag shows the action overlay and releasing closes it', (
      WidgetTester tester,
    ) async {
      await pumpWidget(tester, monsterDeckName);
      final gesture = await dragOnDrawPile(tester, 10);
      expect(find.byType(SelectDeckAction), findsOneWidget);

      await gesture.up();
      await tester.pump();
      expect(find.byType(SelectDeckAction), findsNothing);
    });

    testWidgets('releasing on the empty slot does nothing', (
      WidgetTester tester,
    ) async {
      final deck = GameMethods.getModifierDeck(
        monsterDeckName,
        getIt<GameState>(),
      );
      final blessBefore = deck.getRemovable("bless").value;
      final discardBefore = deck.discardPileSize;

      await pumpWidget(tester, monsterDeckName);
      final gesture = await dragOnDrawPile(tester, 2);
      await gesture.up();
      await tester.pump();

      expect(deck.getRemovable("bless").value, blessBefore);
      expect(deck.discardPileSize, discardBefore);
    });

    testWidgets('a short drag selects shuffle', (WidgetTester tester) async {
      final deck = GameMethods.getModifierDeck(
        monsterDeckName,
        getIt<GameState>(),
      );
      getIt<GameState>().action(
        DrawModifierCardCommand(monsterDeckName, gameState: getIt<GameState>()),
      );
      expect(deck.discardPileSize, greaterThan(0));

      await pumpWidget(tester, monsterDeckName);
      final gesture = await dragOnDrawPile(tester, itemExtent(tester));
      await gesture.up();
      await tester.pump();

      expect(deck.discardPileSize, 0);
    });

    testWidgets('a medium drag adds a bless', (WidgetTester tester) async {
      final deck = GameMethods.getModifierDeck(
        monsterDeckName,
        getIt<GameState>(),
      );
      final blessBefore = deck.getRemovable("bless").value;

      await pumpWidget(tester, monsterDeckName);
      final gesture = await dragOnDrawPile(tester, 2 * itemExtent(tester));
      await gesture.up();
      await tester.pump();

      expect(deck.getRemovable("bless").value, blessBefore + 1);
    });

    testWidgets('a long drag adds a curse', (WidgetTester tester) async {
      final deck = GameMethods.getModifierDeck(
        monsterDeckName,
        getIt<GameState>(),
      );
      final curseBefore = deck.getRemovable("curse").value;

      //overshooting past the last item clamps to it
      await pumpWidget(tester, monsterDeckName);
      final gesture = await dragOnDrawPile(tester, 4 * itemExtent(tester));
      await gesture.up();
      await tester.pump();

      expect(deck.getRemovable("curse").value, curseBefore + 1);
    });

    testWidgets('controller is absent when the setting is disabled', (
      WidgetTester tester,
    ) async {
      getIt<Settings>().enableDeckActionDrag.value = false;

      await pumpWidget(tester, monsterDeckName);
      expect(find.byType(DeckActionController), findsNothing);
    });
  });

  group('DeckActionController long-press menu', () {
    Future<void> openMenu(WidgetTester tester) async {
      await tester.longPress(find.byType(DeckActionController));
      await tester.pump();
    }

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
  });
}

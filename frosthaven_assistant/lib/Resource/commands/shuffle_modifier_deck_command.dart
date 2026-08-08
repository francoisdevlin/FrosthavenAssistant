import '../game_methods.dart';
import '../state/game_state.dart';
import 'command_l10n.dart';

class ShuffleModifierDeckCommand extends Command {
  final String name;
  final GameState _gameState;

  ShuffleModifierDeckCommand(this.name, {required GameState gameState})
      : _gameState = gameState;

  @override
  void execute() {
    final deck = GameMethods.getModifierDeck(name, _gameState);
    deck.shuffle(stateAccess);
  }

  @override
  String describe() {
    if (name.isNotEmpty) {
      return commandL10n.cmdShuffleModifierDeck(name);
    }
    return commandL10n.cmdShuffleMonsterModifierDeck;
  }
}

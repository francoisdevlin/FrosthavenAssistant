import 'package:flutter/material.dart';

import '../Resource/scaling.dart';
import '../Resource/ui_utils.dart';
import 'deck_action.dart';

/// Anchored long-press popup for a modifier deck: one tappable icon per
/// [DeckAction]. The controller positions it above the draw pile and owns
/// dismissal (tap outside).
class DeckActionMenu extends StatelessWidget {
  static const double width = 190.0;
  static const double height = 50.0;
  static const double _kIconSize = 30.0;
  static const double _kSlotSize = 46.0;

  final void Function(DeckAction action) onSelected;

  const DeckActionMenu({super.key, required this.onSelected});

  Widget _buildButton(DeckAction action, double scale) {
    return SizedBox(
        width: DeckActionMenu._kSlotSize * scale,
        height: DeckActionMenu._kSlotSize * scale,
        child: InkWell(
            key: Key('deckAction-${action.name}'),
            onTap: () {
              onSelected(action);
            },
            child: Center(
                child: SizedBox(
                    width: DeckActionMenu._kIconSize * scale,
                    height: DeckActionMenu._kIconSize * scale,
                    child: Image.asset(
                      deckActionIcons[action] ?? "",
                      fit: BoxFit.contain,
                    )))));
  }

  @override
  Widget build(BuildContext context) {
    double scale = getScaleByReference(context);

    return Container(
        decoration: BoxDecoration(
          boxShadow: [cardBoxShadow(scale)],
        ),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: DeckAction.values
                .map((action) => _buildButton(action, scale))
                .toList()));
  }
}

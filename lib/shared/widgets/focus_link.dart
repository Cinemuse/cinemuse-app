import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Corrects where the arrows go from inside [child].
///
/// ▲ and ▼ look for what is straight above or below, so they pass over a
/// lone button at the side, between two rows of cards: [up] and [down] send
/// them there. ◀ and ▶ at the end of a row jump to another row:
/// [isRowStart] and [isRowEnd] keep them where they are.
class FocusLink extends StatelessWidget {
  final FocusNode? up;
  final FocusNode? down;
  final bool isRowStart;
  final bool isRowEnd;
  final Widget child;

  const FocusLink({
    super.key,
    this.up,
    this.down,
    this.isRowStart = false,
    this.isRowEnd = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (_, event) {
        if (event is KeyUpEvent) return KeyEventResult.ignored;
        if ((isRowStart && event.logicalKey == LogicalKeyboardKey.arrowLeft) ||
            (isRowEnd && event.logicalKey == LogicalKeyboardKey.arrowRight)) {
          return KeyEventResult.handled;
        }
        final target = switch (event.logicalKey) {
          LogicalKeyboardKey.arrowUp => up,
          LogicalKeyboardKey.arrowDown => down,
          _ => null,
        };
        // Not on screen: the arrows go on as usual.
        if (target?.context == null) return KeyEventResult.ignored;
        target!.requestFocus();
        return KeyEventResult.handled;
      },
      child: child,
    );
  }
}

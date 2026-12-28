import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/shared/widgets/focus_ring.dart';
import 'package:flutter/material.dart';

/// How long the pill takes to reach another button; the labels change with it.
const _moveTime = Duration(milliseconds: 260);

/// Draws the top bar's pill behind the [NavPillButton]s in [child]: it glides
/// to the [selected] one, and the faint hover slides after the mouse.
///
/// Both are painted where the buttons are at that moment, so a resized window
/// or another language can't leave them behind. With the device's animations
/// off, Flutter's controllers make them jump.
class NavPill extends StatefulWidget {
  /// The [NavPillButton.slot] with the pill.
  final int selected;
  final Widget child;

  const NavPill({super.key, required this.selected, required this.child});

  @override
  State<NavPill> createState() => _NavPillState();
}

class _NavPillState extends State<NavPill> with TickerProviderStateMixin {
  late final _move = AnimationController(
    vsync: this,
    duration: _moveTime,
    value: 1,
  );
  late final _hoverMove = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: 1,
  );
  late final _hoverFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 150),
  );
  late final _repaint = Listenable.merge([_move, _hoverMove, _hoverFade]);

  final _buttons = <int, BuildContext>{};

  /// Where the last move started; null before the first one.
  Rect? _from;
  Rect? _hoverFrom;
  int? _hovered;

  @override
  void didUpdateWidget(NavPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected) return;
    // From where it is now: a click halfway turns it around.
    _from = _rectAt(_from, oldWidget.selected, _move);
    _move.forward(from: 0);
  }

  @override
  void dispose() {
    _move.dispose();
    _hoverMove.dispose();
    _hoverFade.dispose();
    super.dispose();
  }

  void _showHover(int slot) {
    if (_hoverFade.isDismissed) {
      _hoverFrom = null;
    } else if (slot != _hovered) {
      _hoverFrom = _rectAt(_hoverFrom, _hovered, _hoverMove);
      _hoverMove.forward(from: 0);
    }
    _hovered = slot;
    _hoverFade.forward();
  }

  Rect? _rectOf(int? slot) {
    final button = _buttons[slot]?.findRenderObject() as RenderBox?;
    final bar = context.findRenderObject() as RenderBox?;
    if (button == null || bar == null || !button.hasSize) return null;
    return button.localToGlobal(Offset.zero, ancestor: bar) & button.size;
  }

  Rect? _rectAt(Rect? from, int? slot, Animation<double> move) {
    final to = _rectOf(slot);
    if (from == null || to == null) return to;
    return Rect.lerp(from, to, Curves.easeOutCubic.transform(move.value));
  }

  void _paint(Canvas canvas) {
    if (!_hoverFade.isDismissed) {
      final hover = _rectAt(_hoverFrom, _hovered, _hoverMove);
      if (hover != null) {
        final color = AppTheme.accentHoverBg;
        canvas.drawRRect(
          _round(hover),
          Paint()..color = color.withValues(alpha: color.a * _hoverFade.value),
        );
      }
    }
    final pill = _rectAt(_from, widget.selected, _move);
    if (pill == null) return;
    canvas.drawRRect(_round(pill), Paint()..color = AppTheme.accentSelectedBg);
    canvas.drawRRect(
      _round(pill.deflate(0.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = AppTheme.accentSelectedBorder,
    );
  }

  static RRect _round(Rect rect) =>
      RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: MouseRegion(
      onExit: (_) => _hoverFade.reverse(),
      child: CustomPaint(painter: _NavPillPainter(this), child: widget.child),
    ),
  );
}

class _NavPillPainter extends CustomPainter {
  final _NavPillState _pill;

  _NavPillPainter(this._pill) : super(repaint: _pill._repaint);

  @override
  void paint(Canvas canvas, Size size) => _pill._paint(canvas);

  @override
  bool shouldRepaint(_NavPillPainter oldDelegate) => true;
}

/// A button of the top bar: a tab with its [label], or a round [icon] with
/// the label as its tooltip. The [NavPill] around it draws its background.
class NavPillButton extends StatefulWidget {
  /// Its place in the bar, from 0.
  final int slot;
  final String label;
  final IconData? icon;

  /// A new version is out (on Settings).
  final bool showsDot;
  final bool isSelected;
  final VoidCallback onTap;
  final FocusNode focusNode;
  final FocusOnKeyEventCallback onKeyEvent;

  const NavPillButton({
    super.key,
    required this.slot,
    required this.label,
    this.icon,
    this.showsDot = false,
    required this.isSelected,
    required this.onTap,
    required this.focusNode,
    required this.onKeyEvent,
  });

  @override
  State<NavPillButton> createState() => _NavPillButtonState();
}

class _NavPillButtonState extends State<NavPillButton> {
  static const _height = 38.0;

  late final _NavPillState _pill;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _pill = context.findAncestorStateOfType<_NavPillState>()!;
    _pill._buttons[widget.slot] = context;
  }

  @override
  void dispose() {
    _pill._buttons.remove(widget.slot);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final button = Focus(
      focusNode: widget.focusNode,
      onKeyEvent: widget.onKeyEvent,
      onFocusChange: (focused) => setState(() => _isFocused = focused),
      // Painted outside: shows on the active tab, never resizes (REV-249/250).
      child: FocusRing(
        isVisible: _isFocused,
        borderRadius: AppTheme.radiusFull,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            // The Focus above is the only Tab stop (REV-57).
            canRequestFocus: false,
            onTap: widget.onTap,
            onHover: (isHovered) {
              if (isHovered) _pill._showHover(widget.slot);
            },
            borderRadius: AppTheme.radiusFull,
            mouseCursor: SystemMouseCursors.click,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            // The highlight goes with the ring.
            child: ValueListenableBuilder(
              valueListenable: FocusRing.isKeyInput,
              builder: (context, isKeyInput, _) =>
                  _buildFace(context, showsFocus: _isFocused && isKeyInput),
            ),
          ),
        ),
      ),
    );
    if (widget.icon == null) return button;
    return Tooltip(message: widget.label, child: button);
  }

  Widget _buildFace(BuildContext context, {required bool showsFocus}) {
    final theme = Theme.of(context);
    final icon = widget.icon;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: _height,
      width: icon == null ? null : _height,
      padding: EdgeInsets.symmetric(horizontal: icon == null ? 21 : 0),
      decoration: BoxDecoration(
        color: showsFocus && !widget.isSelected
            ? theme.focusColor
            : Colors.transparent,
        borderRadius: AppTheme.radiusFull,
      ),
      child: Center(
        widthFactor: 1,
        child: TweenAnimationBuilder(
          tween: Tween<double>(end: widget.isSelected ? 1 : 0),
          duration: _moveTime,
          builder: (context, selected, _) {
            final color = theme.colorScheme.onSurface.withValues(
              alpha: showsFocus ? 1 : 0.6 + 0.4 * selected,
            );
            if (icon == null) return _Label(widget.label, color, selected);
            return Badge(
              isLabelVisible: widget.showsDot,
              backgroundColor: AppTheme.accent,
              smallSize: 8,
              child: Icon(icon, color: color, size: 20),
            );
          },
        ),
      ),
    );
  }
}

/// A tab's name, as wide as its bold one: the bar never moves when the
/// selected tab turns bold.
class _Label extends StatelessWidget {
  final String text;
  final Color color;

  /// 0 to 1, on its way to selected.
  final double selected;

  const _Label(this.text, this.color, this.selected);

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontSize: 14, fontWeight: FontWeight.bold);
    return Stack(
      alignment: Alignment.center,
      children: [
        // Keeps the room, never painted.
        Visibility.maintain(
          visible: false,
          child: ExcludeSemantics(
            child: RichText(
              text: TextSpan(
                text: text,
                style: DefaultTextStyle.of(context).style.merge(bold),
              ),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            ),
          ),
        ),
        Text(
          text,
          maxLines: 1,
          style: bold.copyWith(
            color: color,
            // Not bold on focus alone (REV-250).
            fontWeight: FontWeight.lerp(
              FontWeight.w500,
              FontWeight.bold,
              selected,
            ),
          ),
        ),
      ],
    );
  }
}

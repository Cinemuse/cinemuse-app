import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/services/system/app_full_screen.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/updates/application/update_service.dart';
import 'package:cinemuse_app/features/navigation/presentation/nav_pill.dart';
import 'package:cinemuse_app/features/navigation/presentation/window_buttons.dart';
import 'package:cinemuse_app/shared/widgets/focus_ring.dart';
import 'package:cinemuse_app/shared/widgets/window_drag_area.dart';

/// Top bar of the app shell.
///
/// [isCompact] comes from the shell (`Breakpoints.isCompact`), so the shell
/// and the navbar always agree on the layout (REV-51): wide windows get the
/// tab pill on every platform, narrow ones get logo + search + Settings
/// (the tabs are in the bottom bar then).
class AppNavbar extends ConsumerStatefulWidget {
  final int currentIndex;
  final bool isCompact;

  /// While Settings or the search is open, the pill is on its icon.
  final bool isSettingsOpen;
  final bool isSearchOpen;
  final ValueChanged<int> onTap;
  final VoidCallback? onSettingsTap;
  final VoidCallback? onSearchTap;

  /// Down from the bar: focuses the page opened over the tabs (a title page,
  /// Settings) and returns true; false when no page is open.
  final bool Function()? onFocusOpenPage;

  const AppNavbar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.isCompact = false,
    this.isSettingsOpen = false,
    this.isSearchOpen = false,
    this.onSettingsTap,
    this.onSearchTap,
    this.onFocusOpenPage,
  });

  @override
  ConsumerState<AppNavbar> createState() => _AppNavbarState();
}

class _AppNavbarState extends ConsumerState<AppNavbar> {
  late final List<FocusNode> _pillFocusNodes;

  @override
  void initState() {
    super.initState();
    _pillFocusNodes = List.generate(
      6,
      (index) => FocusNode(debugLabel: 'NavbarPill_$index'),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(topNavbarFocusActionProvider.notifier).set(_focusActiveItem);
      }
    });
  }

  @override
  void dispose() {
    for (final node in _pillFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  List<int> get _tabIndices => [
    NavTab.home,
    NavTab.explore,
    NavTab.liveTv,
    NavTab.profile,
  ];

  void _focusActiveItem() {
    // The provider keeps this callback after the navbar is removed (Live TV
    // full window), and `ref` can't be used in dispose() to clear it (REV-55).
    if (!mounted) return;
    final tabIndices = _tabIndices;
    final activeSlot = tabIndices.indexOf(widget.currentIndex);
    final targetSlot = (activeSlot == -1 ? 0 : activeSlot).clamp(
      0,
      tabIndices.length - 1,
    );
    if (targetSlot >= 0 && targetSlot < _pillFocusNodes.length) {
      _pillFocusNodes[targetSlot].requestFocus();
    }
  }

  KeyEventResult _handlePillKeyEvent(int slot, FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final tabIndices = _tabIndices;
    final lastSlot = tabIndices.length + 1;

    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (slot > 0) _pillFocusNodes[slot - 1].requestFocus();
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      if (slot < lastSlot) _pillFocusNodes[slot + 1].requestFocus();
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      // The tab is hidden under an open page: Down goes back to the page.
      if (widget.onFocusOpenPage?.call() ?? false) {
        return KeyEventResult.handled;
      }
      final actions = ref.read(pageContentFocusActionsProvider);
      final currentAction = actions[widget.currentIndex];
      if (currentAction != null) {
        currentAction();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      return KeyEventResult.handled;
    }

    final isActivationKey =
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter ||
        event.logicalKey == LogicalKeyboardKey.select ||
        event.logicalKey == LogicalKeyboardKey.space ||
        event.logicalKey == LogicalKeyboardKey.gameButtonA;

    if (isActivationKey) {
      if (slot >= 0 && slot < tabIndices.length) {
        widget.onTap(tabIndices[slot]);
        return KeyEventResult.handled;
      } else if (slot == tabIndices.length) {
        widget.onSearchTap?.call();
        return KeyEventResult.handled;
      } else if (slot == tabIndices.length + 1) {
        widget.onSettingsTap?.call();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = PlatformInfo.isDesktop;
    // In full screen there is no window to drag, maximise or restore.
    final hasWindow =
        PlatformInfo.hasWindowControls && !ref.watch(appFullScreenProvider);
    final l10n = AppLocalizations.of(context)!;

    final navbarDecoration = BoxDecoration(
      color: theme.colorScheme.surface,
      border: Border(
        bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
    );

    // On phones and tablets, keep clear of the status bar / notch.
    final padding = EdgeInsets.fromLTRB(
      AppTheme.getResponsiveHorizontalPadding(context),
      isDesktop ? 16 : MediaQuery.paddingOf(context).top + 12,
      AppTheme.getResponsiveHorizontalPadding(context),
      16,
    );

    // Copies of wordmark.png made at this height, one per screen scale (the
    // folders 1.25x to 4.0x): a browser shrinking the big file leaves its thin
    // letters jagged.
    final logo = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => widget.onTap(0),
        child: Image.asset('assets/wordmark-bar.png', height: 32),
      ),
    );

    if (widget.isCompact) {
      return Container(
        decoration: navbarDecoration,
        padding: padding,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            logo,
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _NavIconButton(
                  icon: Icons.search,
                  tooltip: l10n.navSearch,
                  onTap: () => widget.onSearchTap?.call(),
                  size: 24,
                ),
                const SizedBox(width: 8),
                _NavIconButton(
                  icon: Icons.settings_outlined,
                  tooltip: l10n.settingsTitle,
                  onTap: () => widget.onSettingsTap?.call(),
                  showsDot: ref.watch(hasUpdateProvider),
                  size: 24,
                ),
              ],
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      child: Stack(
        children: [
          // Background; on desktop it also drags the frameless window.
          Positioned.fill(
            child: hasWindow
                ? WindowDragArea(child: Container(decoration: navbarDecoration))
                : DecoratedBox(decoration: navbarDecoration),
          ),
          Container(
            padding: padding,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                logo,
                _buildPill(theme),
                // Balances the logo so the pill stays near the centre, and
                // leaves room for the window buttons on desktop.
                const SizedBox(width: 120),
              ],
            ),
          ),
          if (hasWindow)
            const Positioned(
              top: 0,
              right: 0,
              bottom: 0,
              child: AppWindowButtons(),
            ),
        ],
      ),
    );
  }

  Widget _buildPill(ThemeData theme) {
    final l10n = AppLocalizations.of(context)!;
    final tabs = [
      (tabIndex: NavTab.home, label: l10n.navHome),
      (tabIndex: NavTab.explore, label: l10n.navExplore),
      (tabIndex: NavTab.liveTv, label: l10n.navLiveTV),
      (tabIndex: NavTab.profile, label: l10n.navLibrary),
    ];
    final searchSlot = tabs.length;
    final settingsSlot = tabs.length + 1;

    final selectedSlot = widget.isSearchOpen
        ? searchSlot
        : widget.isSettingsOpen
        ? settingsSlot
        : _tabIndices.indexOf(widget.currentIndex);

    NavPillButton button(
      int slot,
      String label,
      VoidCallback onTap, {
      IconData? icon,
      bool showsDot = false,
    }) => NavPillButton(
      slot: slot,
      label: label,
      icon: icon,
      showsDot: showsDot,
      isSelected: slot == selectedSlot,
      onTap: onTap,
      focusNode: _pillFocusNodes[slot],
      onKeyEvent: (node, event) => _handlePillKeyEvent(slot, node, event),
    );

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.5),
        borderRadius: AppTheme.radiusFull,
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      padding: const EdgeInsets.all(4),
      child: NavPill(
        selected: selectedSlot,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (slot, tab) in tabs.indexed) ...[
              if (slot > 0) const SizedBox(width: 4),
              button(slot, tab.label, () => widget.onTap(tab.tabIndex)),
            ],
            const _NavDivider(),
            button(
              searchSlot,
              l10n.navSearch,
              () => widget.onSearchTap?.call(),
              icon: Icons.search,
            ),
            const SizedBox(width: 4),
            button(
              settingsSlot,
              l10n.settingsTitle,
              () => widget.onSettingsTap?.call(),
              icon: Icons.settings_outlined,
              showsDot: ref.watch(hasUpdateProvider),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round icon button of the narrow top bar (search, Settings).
class _RoundNavIcon extends StatelessWidget {
  final IconData icon;
  final bool isFocused;
  final VoidCallback onTap;
  final double size;

  /// A new version is out (on Settings).
  final bool showsDot;

  const _RoundNavIcon({
    required this.icon,
    required this.isFocused,
    required this.onTap,
    required this.size,
    this.showsDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    return FocusRing(
      isVisible: isFocused,
      borderRadius: AppTheme.radiusFull,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          // A Focus around it is the only Tab stop (REV-57).
          canRequestFocus: false,
          onTap: onTap,
          mouseCursor: SystemMouseCursors.click,
          borderRadius: BorderRadius.circular(20),
          hoverColor: theme.hoverColor,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFocused ? theme.focusColor : Colors.transparent,
            ),
            child: Badge(
              isLabelVisible: showsDot,
              backgroundColor: AppTheme.accent,
              smallSize: 8,
              child: Icon(
                icon,
                color: isFocused ? onSurface : onSurface.withValues(alpha: 0.7),
                size: size,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The narrow top bar's round button with its tooltip: search, Settings.
class _NavIconButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  final bool showsDot;

  const _NavIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.size,
    this.showsDot = false,
  });

  @override
  State<_NavIconButton> createState() => _NavIconButtonState();
}

class _NavIconButtonState extends State<_NavIconButton> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (focused) => setState(() => _isFocused = focused),
      child: Tooltip(
        message: widget.tooltip,
        // The highlight goes with the ring.
        child: ValueListenableBuilder(
          valueListenable: FocusRing.isKeyInput,
          builder: (context, isKeyInput, _) => _RoundNavIcon(
            icon: widget.icon,
            isFocused: _isFocused && isKeyInput,
            onTap: widget.onTap,
            size: widget.size,
            showsDot: widget.showsDot,
          ),
        ),
      ),
    );
  }
}

class _NavDivider extends StatelessWidget {
  const _NavDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: Colors.white.withValues(alpha: 0.1),
    );
  }
}

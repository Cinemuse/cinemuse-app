import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/shared/widgets/focus_ring.dart';
import 'package:flutter/material.dart';

class AppTheme {
  // Colors
  static const Color primary = Color(0xFF0f0518);
  static const Color secondary = Color(0xFF1a0b2e);
  static const Color glass = Color(0xF20f0518); // rgba(15, 5, 24, 0.95)

  static const Color accent = Color(0xFFd946ef); // Pink/Purple
  static const Color accentHover = Color(0xFFc026d3);
  static const Color accentGlow = Color(0x40d946ef); // rgba(217, 70, 239, 0.25)
  static Color get accentHoverBg => accent.withValues(alpha: 0.1);

  // The item that is picked, strong enough to tell it from a hover.
  static Color get accentSelectedBg => accent.withValues(alpha: 0.25);
  static Color get accentSelectedBorder => accent.withValues(alpha: 0.5);

  static const Color favorites = Color(0xFFef4444); // Red 500
  static const Color watchlist = Color(0xFFeab308); // Yellow 500

  static const Color star = Color(0xFFffc107); // Amber 500

  // The rating wreath's leaves, from the bottom up: pink turning violet on the
  // left, cyan turning blue on the right, as in the logo's laurel crown.
  static const List<Color> wreathLeftLeaves = [
    Color(0xFFe24df2),
    Color(0xFFd653f2),
    Color(0xFFbf5ef2),
    Color(0xFFa56cf2),
    Color(0xFF9478f3),
  ];
  static const List<Color> wreathRightLeaves = [
    Color(0xFF1fe3e3),
    Color(0xFF2ed4e8),
    Color(0xFF3cc6ef),
    Color(0xFF55aef3),
    Color(0xFF6f96f6),
  ];
  static const Color wreathEmptyLeaf = Color(0x3DFFFFFF); // 24% white

  static const Color success = Color(0xFF22c55e); // Green 500
  static const Color info = Color(0xFF3b82f6); // Blue 500
  static const Color warning = Color(0xFFf59e0b); // Amber 500
  static const Color error = Colors.redAccent;

  static const Color surface = secondary;
  static const Color border = Color(0x33d946ef); // rgba(217, 70, 239, 0.2)

  static const Color textWhite = Color(0xFFffffff);
  static const Color textSecondary = Color(0xFFe5e7eb); // Gray 200
  static const Color textMuted = Color(0xFF9ca3af); // Gray 400

  static const Color surfaceOverlay = Color(
    0x8C000000,
  ); // 55% black for frosted HUDs
  static const Color borderSubtle = Color(
    0x26FFFFFF,
  ); // 15% white for glass borders

  /// The fade under a name written on a picture (Explore's picture
  /// buttons), so it reads on light images: the background at 85%.
  static const Color pictureScrim = Color(0xD90f0518);

  // Stream Metadata Badge Tokens
  static const Color badgeHdr = Color(0xFFf97316); // Orange 500
  static const Color badgeResolution = Color(0xFF3b82f6); // Blue 500
  static const Color badgeSize = Color(0xFF06b6d4); // Cyan 500
  static const Color badgeAudio = Color(0xFF8b5cf6); // Purple 500

  // Standard Border Radii
  static const BorderRadius radiusSm = BorderRadius.all(Radius.circular(4));
  static const BorderRadius radiusMd = BorderRadius.all(Radius.circular(8));
  static const BorderRadius radius12 = BorderRadius.all(Radius.circular(12));
  static const BorderRadius radiusLg = BorderRadius.all(Radius.circular(16));
  static const BorderRadius radiusXl = BorderRadius.all(Radius.circular(20));
  static const BorderRadius radiusFull = BorderRadius.all(Radius.circular(999));

  // Focus ring (REV-252): sharp white line a small gap outside the item,
  // no glow. Drawn by `FocusRing` (shared/widgets/focus_ring.dart).
  static const Color focusRing = Color(0xFFffffff);
  static const double focusRingWidth = 3;
  static const double focusRingGap = 3;

  // Shadows
  static const List<BoxShadow> shadowNeonSm = [
    BoxShadow(color: accentGlow, blurRadius: 8, spreadRadius: 0),
  ];

  /// Standard card drop shadow. Used by MediaCard, BackdropCard.
  static const List<BoxShadow> shadowCard = [
    BoxShadow(
      color: Color(0x80000000), // black 50%
      blurRadius: 8,
      offset: Offset(0, 4),
    ),
  ];

  /// Accent glow under CTA buttons (Play, Resume).
  static const List<BoxShadow> shadowAccentGlow = [
    BoxShadow(
      color: Color(0x66d946ef), // accent 40%
      blurRadius: 12,
      offset: Offset(0, 6),
    ),
  ];

  /// Subtle decorative glow for icons/badges.
  static const List<BoxShadow> shadowSubtleGlow = [
    BoxShadow(
      color: Color(0x05FFFFFF), // white 2%
      blurRadius: 16,
    ),
  ];

  /// Hand cursor on everything clickable, arrow when disabled. Flutter's
  /// desktop default is the arrow (native style); the app uses the hand
  /// everywhere, like its cards (REV-246).
  static const WidgetStateMouseCursor clickCursor =
      WidgetStateMouseCursor.clickable;

  /// A button's overlay with the brand's hover. Flutter's buttons default to
  /// a tint of their icon or text colour, which is grey on a white one. A
  /// press and the focus use [rest], or else the button's own look.
  static WidgetStateProperty<Color?> hoverOverlay([Color? rest]) =>
      WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.focused)) {
          return rest?.withValues(alpha: 0.1);
        }
        return states.contains(WidgetState.hovered) ? accentHoverBg : null;
      });

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: primary,
      primaryColor: primary,

      // Text Theme
      textTheme: ThemeData.dark().textTheme.apply(
        fontFamily: 'Outfit',
        bodyColor: textWhite,
        displayColor: textWhite,
      ),

      // AppBar Theme
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: textWhite),
        titleTextStyle: TextStyle(
          color: textWhite,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),

      // Input Decoration
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: secondary.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accent),
        ),
        hintStyle: const TextStyle(color: textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),

      // Focus & Hover
      focusColor: accentHoverBg,
      hoverColor: accentHoverBg,

      // ElevatedButton Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          mouseCursor: clickCursor,
          backgroundBuilder: ButtonFocusRing.builder,
          // Disabled first: a greyed button must not look pressable
          // (REV-313). Buttons with their own `styleFrom` colours fall back
          // here when disabled, as `styleFrom` only sets the enabled ones.
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return Colors.white.withValues(alpha: 0.08);
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return accentHover;
            }
            return accent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? textMuted : textWhite,
          ),
          side: const WidgetStatePropertyAll(BorderSide.none),
          elevation: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return 0;
            if (states.contains(WidgetState.focused)) return 4;
            if (states.contains(WidgetState.hovered)) return 4;
            return 2;
          }),
          shadowColor: const WidgetStatePropertyAll(accentGlow),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return accent.withValues(alpha: 0.12);
            }
            return null;
          }),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      ),

      // OutlinedButton Theme
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          mouseCursor: clickCursor,
          backgroundBuilder: ButtonFocusRing.builder,
          foregroundColor: const WidgetStatePropertyAll(textWhite),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused) ||
                states.contains(WidgetState.hovered)) {
              return BorderSide(
                color: accent.withValues(alpha: 0.5),
                width: 1.5,
              );
            }
            return BorderSide(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1.5,
            );
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return accentHoverBg;
            }
            if (states.contains(WidgetState.hovered)) {
              return accent.withValues(alpha: 0.08);
            }
            return Colors.transparent;
          }),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return accent.withValues(alpha: 0.12);
            }
            return null;
          }),
          elevation: const WidgetStatePropertyAll(0),
          shadowColor: const WidgetStatePropertyAll(accentGlow),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      ),

      // TextButton Theme
      textButtonTheme: TextButtonThemeData(
        style:
            TextButton.styleFrom(
              foregroundColor: textWhite,
              textStyle: const TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w600,
              ),
            ).copyWith(
              mouseCursor: clickCursor,
              backgroundBuilder: ButtonFocusRing.builder,
              overlayColor: hoverOverlay(textWhite),
            ),
      ),
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(
          mouseCursor: clickCursor,
          backgroundBuilder: ButtonFocusRing.builder,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          mouseCursor: clickCursor,
          backgroundBuilder: ButtonFocusRing.builder,
          overlayColor: hoverOverlay(),
        ),
      ),
      popupMenuTheme: const PopupMenuThemeData(mouseCursor: clickCursor),

      // Icon Theme
      iconTheme: const IconThemeData(color: textWhite),

      // Color Scheme
      colorScheme: const ColorScheme.dark(
        primary: accent,
        secondary: accentHover,
        surface: surface,
        surfaceContainer: secondary,
        onSurface: textWhite,
        error: error,
      ),
    );
  }

  static double getResponsiveHorizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < Breakpoints.compact) return 16;
    return width * 0.05;
  }

  /// Layout offset for overlapping the hero section with downstream content rails.
  /// On mobile, content overlaps slightly (-24px), whereas desktop/TV uses a deeper overlap (-60px).
  /// If offline banner or similar top spacing exists, offset is 0.
  static double getHeroContentOverlap({
    required bool isMobile,
    bool isOffline = false,
  }) {
    if (isOffline) return 0.0;
    return isMobile ? -24.0 : -60.0;
  }

  static TextStyle monoStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? letterSpacing,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'Fira Code',
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle get taglineStyle {
    return const TextStyle(
      fontFamily: 'Lora',
      color: accent,
      fontStyle: FontStyle.italic,
      fontSize: 18,
      fontWeight: FontWeight.w500,
    );
  }
}

class DesktopTypography {
  static const heroTitle = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 48,
    fontWeight: FontWeight.w900,
    height: 1.1,
    color: AppTheme.textWhite,
  );

  /// [heroTitle] on a phone.
  static const heroTitleCompact = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 24,
    fontWeight: FontWeight.w800,
    height: 1.15,
    color: AppTheme.textWhite,
  );

  static const sectionHeader = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppTheme.textWhite,
  );

  static const bentoHeader = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppTheme.textWhite,
    letterSpacing: 1.1,
  );

  static const subtitle = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppTheme.textWhite,
  );

  static const bodyPrimary = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppTheme.textSecondary,
    height: 1.6,
  );

  static const bodySecondary = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppTheme.textSecondary,
  );

  /// Explore's heading sentence on the TV and the PC, and its smaller size
  /// when it would take more than two lines.
  static const exploreSentence = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 32,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppTheme.textWhite,
  );
  static const exploreSentenceSmall = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 26,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppTheme.textWhite,
  );

  /// [exploreSentence] on a phone, and its size past three lines.
  static const exploreSentenceCompact = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppTheme.textWhite,
  );
  static const exploreSentenceCompactSmall = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppTheme.textWhite,
  );

  /// A button's name on Explore's opening screen (on a picture or alone).
  static const exploreTileLabel = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.15,
    color: AppTheme.textWhite,
  );

  /// The small words on Explore's buttons: a service's name, a country's
  /// code.
  static const exploreTileCaption = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppTheme.textSecondary,
  );

  /// A settings row's current value: a choice row's, or the one between
  /// an arrow row's arrows.
  static const settingsValue = TextStyle(
    color: AppTheme.accent,
    fontWeight: FontWeight.w600,
    fontSize: 14,
  );

  static const captionMeta = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 16,
    fontWeight: FontWeight.w400, // Reduced from 500 for better secondary feel
    color: AppTheme.textMuted,
    letterSpacing: 0.2,
  );
}

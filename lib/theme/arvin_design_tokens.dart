/// Shared geometric tokens for Arvin's existing product design system.
///
/// Brand/semantic colors and typography remain owned by ArvinColors and
/// AppFonts. These values centralize geometry only; they do not introduce a
/// second theme or component registry.
abstract final class ArvinSpacing {
  static const double none = 0;
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class ArvinRadius {
  static const double small = 8;
  static const double menu = 14;
  static const double card = 16;
  static const double large = 20;
  static const double pill = 999;
}

abstract final class ArvinSizes {
  static const double minTouchTarget = 48;
  static const double menuItemHeight = 48;
  static const double iconSmall = 18;
  static const double iconDefault = 24;
  static const double iconLarge = 32;
}

abstract final class ArvinElevation {
  static const double card = 1;
  static const double floating = 4;
  static const double menu = 8;
}

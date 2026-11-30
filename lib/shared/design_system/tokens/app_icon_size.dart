/// Icon sizes (final.md §14, §19 N12): every icon takes one of these, so the
/// same kind of icon is the same size on every screen.
abstract final class AppIconSize {
  /// In a line of small text: a check's way, a report's photo count.
  static const xs = 14.0;

  /// A small action inside a row: clear filters, remove a photo.
  static const sm = 16.0;

  /// Beside a caption or a link: a password rule, a link's icon, a clear
  /// button inside a field.
  static const md = 18.0;

  /// A field's leading icon, a button's, a panel's, a tile's.
  static const lg = 20.0;

  /// A result's icon on the camera.
  static const xl = 28.0;

  /// A card's own icon: the result's shield, the picture placeholder.
  static const xxl = 32.0;

  /// The loader's shield.
  static const loader = 44.0;

  /// An empty state's icon.
  static const empty = 48.0;

  /// Every chevron that opens something.
  static const double chevron = lg;

  /// A spinner in a pill (the scanner's status).
  static const double spinnerSmall = xs;

  /// A spinner in a button.
  static const spinnerMedium = 22.0;

  /// A page's spinner, Splash's and a photo's.
  static const double spinnerLarge = xxl;
}

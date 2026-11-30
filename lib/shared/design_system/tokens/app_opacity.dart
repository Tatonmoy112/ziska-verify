/// How see-through a colour is drawn (final.md §14, §19 N12): every
/// `withValues(alpha:)` takes one of these.
abstract final class AppOpacity {
  /// Fully clear: where a gradient starts.
  static const none = 0.0;

  /// A grid barely seen on the dark camera.
  static const faint = 0.05;

  /// A colour behind its own text or icon: a pill, a halo.
  static const tint = 0.12;

  /// White over navy or the camera: a glass button.
  static const glass = 0.15;

  /// A count on a chosen (navy) chip.
  static const onNavyChip = 0.2;

  /// The splash's dotted pattern.
  static const pattern = 0.22;

  /// The scan line's soft glow.
  static const glow = 0.25;

  /// A coloured border round a tinted panel or card.
  static const line = 0.35;

  /// A disabled button's fill and border.
  static const disabled = 0.45;

  /// A disabled button's text.
  static const disabledText = 0.7;

  /// A dark pill over the camera picture.
  static const overlay = 0.75;

  /// The camera's veil around the scan frame.
  static const veil = 0.78;

  /// White text that is not the title, on navy.
  static const onNavyText = 0.85;
}

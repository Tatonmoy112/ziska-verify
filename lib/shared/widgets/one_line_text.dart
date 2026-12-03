import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A text that is one line on a large phone, one line on every phone
/// (final.md §19 N19; production audit step 9): where it does not fit, it
/// is drawn smaller, down to [minScale]; past that it wraps at its full
/// size. It is never cut. At a font size above [largestOneLineFont] (the
/// phone's accessibility sizes) it simply wraps, so the person's large
/// font is kept.
class OneLineText extends StatelessWidget {
  const OneLineText(
    this.data, {
    this.style,
    this.textAlign,
    this.minScale = smallest,
    super.key,
  }) : keepsLine = false;

  /// A number (a phone number, a serial, a batch, a code): always one
  /// line, drawn as small as it must be, at every font size; a number is
  /// never split (the user's choice of 2026-12-03, final.md §19 N19).
  const OneLineText.number(
    this.data, {
    this.style,
    this.textAlign,
    super.key,
  }) : minScale = 0,
       keepsLine = true;

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;

  /// The smallest it is drawn, as a share of its size.
  final double minScale;

  /// One line at a large font too ([OneLineText.number]).
  final bool keepsLine;

  /// The smallest a text is drawn to keep one line: 80% (the user's rule).
  static const double smallest = 0.8;

  /// Up to this font size, one line is kept (the user's rule of
  /// 2026-12-02).
  static const double largestOneLineFont = 1.3;

  @override
  Widget build(BuildContext context) {
    final text = Text(data, style: style, textAlign: textAlign);
    final font = MediaQuery.textScalerOf(context).scale(1);
    if (!keepsLine && font > largestOneLineFont + 0.001) return text;
    return _OneLine(
      minScale: minScale,
      alignment: _alignment(
        textAlign ?? TextAlign.start,
        Directionality.of(context),
      ),
      child: text,
    );
  }

  /// Where the line sits in a wider box: 0 at the left, 1 at the right.
  static double _alignment(TextAlign align, TextDirection direction) {
    final rtl = direction == TextDirection.rtl;
    return switch (align) {
      TextAlign.center => 0.5,
      TextAlign.right => 1,
      TextAlign.end => rtl ? 0 : 1,
      TextAlign.left || TextAlign.justify => 0,
      TextAlign.start => rtl ? 1 : 0,
    };
  }
}

/// A group (chips, counters, a row of details) that is one row on a large
/// phone, one row on every phone, as [OneLineText] is one line: drawn
/// smaller where it must, down to [minScale]; past that it wraps to more
/// rows at its full size; above [OneLineText.largestOneLineFont] it simply
/// wraps (final.md §19 N19; production audit P-95 … P-97). A [Wrap] laid
/// out with no width limit is one row, which is what is measured.
class OneLineGroup extends StatelessWidget {
  const OneLineGroup({
    required this.children,
    this.spacing = 0,
    this.runSpacing = 0,
    this.alignment = WrapAlignment.start,
    this.minScale = OneLineText.smallest,
    super.key,
  });

  final List<Widget> children;
  final double spacing;
  final double runSpacing;
  final WrapAlignment alignment;
  final double minScale;

  @override
  Widget build(BuildContext context) {
    final wrap = Wrap(
      spacing: spacing,
      runSpacing: runSpacing,
      alignment: alignment,
      children: children,
    );
    final font = MediaQuery.textScalerOf(context).scale(1);
    if (font > OneLineText.largestOneLineFont + 0.001) return wrap;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return _OneLine(
      minScale: minScale,
      alignment: switch (alignment) {
        WrapAlignment.center => 0.5,
        WrapAlignment.end => rtl ? 0 : 1,
        _ => rtl ? 1 : 0,
      },
      child: wrap,
    );
  }
}

class _OneLine extends SingleChildRenderObjectWidget {
  const _OneLine({
    required this.minScale,
    required this.alignment,
    required super.child,
  });

  final double minScale;
  final double alignment;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOneLine(minScale, alignment);

  @override
  void updateRenderObject(BuildContext context, _RenderOneLine renderObject) {
    renderObject
      ..minScale = minScale
      ..alignment = alignment;
  }
}

/// Lays its text out on one line; scales it down to fit, or, below
/// [minScale], lays it out again in the room, wrapping.
class _RenderOneLine extends RenderProxyBox {
  _RenderOneLine(this._minScale, this._alignment);

  double _minScale;
  double get minScale => _minScale;
  set minScale(double value) {
    if (value == _minScale) return;
    _minScale = value;
    markNeedsLayout();
  }

  double _alignment;
  double get alignment => _alignment;
  set alignment(double value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsLayout();
  }

  double _scale = 1;
  double _dx = 0;

  /// The plan for [constraints]: the scale, the child's constraints and
  /// the child's size; [size] is [child]'s size under those constraints.
  ({double scale, BoxConstraints inner}) _plan(
    BoxConstraints constraints,
    Size Function(BoxConstraints) size,
  ) {
    final line = BoxConstraints(maxHeight: constraints.maxHeight);
    final room = constraints.maxWidth;
    final natural = size(line);
    if (!room.isFinite || natural.width <= room) {
      return (scale: 1, inner: line);
    }
    final scale = room / natural.width;
    if (scale >= _minScale) return (scale: scale, inner: line);
    return (
      scale: 1,
      inner: BoxConstraints(maxWidth: room, maxHeight: constraints.maxHeight),
    );
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    final plan = _plan(constraints, (c) {
      child.layout(c, parentUsesSize: true);
      return child.size;
    });
    if (child.constraints != plan.inner) {
      child.layout(plan.inner, parentUsesSize: true);
    }
    _scale = plan.scale;
    final drawn = child.size * _scale;
    size = constraints.constrain(drawn);
    _dx = (size.width - drawn.width).clamp(0, double.infinity) * _alignment;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    final plan = _plan(constraints, child.getDryLayout);
    return constraints.constrain(child.getDryLayout(plan.inner) * plan.scale);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      child?.getMinIntrinsicWidth(height) ?? 0;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      child?.getMaxIntrinsicWidth(height) ?? 0;

  double _height(double width, double Function(double) of) {
    final child = this.child;
    if (child == null) return 0;
    final natural = child.getMaxIntrinsicWidth(double.infinity);
    if (!width.isFinite || natural <= width) return of(double.infinity);
    final scale = width / natural;
    return scale >= _minScale ? of(double.infinity) * scale : of(width);
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height(width, (w) => child!.getMinIntrinsicHeight(w));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height(width, (w) => child!.getMaxIntrinsicHeight(w));

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final distance = child?.getDistanceToActualBaseline(baseline);
    return distance == null ? null : distance * _scale;
  }

  Matrix4 get _transform =>
      Matrix4.translationValues(_dx, 0, 0)..scaleByDouble(_scale, _scale, 1, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (_scale == 1) {
      layer = null;
      context.paintChild(child, offset + Offset(_dx, 0));
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      (context, offset) => context.paintChild(child, offset),
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_transform);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintTransform(
      transform: _transform,
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }
}

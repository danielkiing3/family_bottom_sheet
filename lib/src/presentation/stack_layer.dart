part of 'family_modal_route.dart';

/// How deep [index] sits behind the front sheet: the sum of how far each
/// sheet above it has come in. Moves smoothly as sheets open and close.
double _depthOf(int index, List<_SheetView> sheets) {
  var depth = 0.0;
  for (var i = index + 1; i < sheets.length; i++) {
    depth += sheets.elementAt(i).progress;
  }
  return depth;
}

/// Wraps one sheet in the look of its place in the stack. The widget shape
/// never changes with depth, so a sheet keeps its state as others come and go.
class _StackLayer extends StatelessWidget {
  const _StackLayer({
    required this.depth,
    required this.isFront,
    required this.style,
    required this.child,
  });

  final double depth;
  final bool isFront;
  final FamilyStackStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Fully visible up to maxVisibleBehind, then fading out over one level.
    final opacity =
        (style.maxVisibleBehind + 1 - depth).clamp(0.0, 1.0).toDouble();
    final scale = (1 - style.scaleStep * depth).clamp(0.0, 1.0).toDouble();
    final dim = (style.dimStep * depth).clamp(0.0, 1.0).toDouble();

    return IgnorePointer(
      ignoring: !isFront,
      child: ExcludeFocus(
        excluding: !isFront,
        child: ExcludeSemantics(
          excluding: !isFront,
          child: TickerMode(
            enabled: opacity > 0,
            child: Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.topCenter,
                child: _StackDim(
                  color: style.dimColor.withValues(alpha: dim),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Darkens what its child paints, following the child's own shape, and adds no
/// layer at all while [color] is transparent.
class _StackDim extends SingleChildRenderObjectWidget {
  const _StackDim({required this.color, super.child});

  final Color color;

  @override
  _RenderStackDim createRenderObject(BuildContext context) =>
      _RenderStackDim(color);

  @override
  void updateRenderObject(BuildContext context, _RenderStackDim renderObject) {
    renderObject.color = color;
  }
}

class _RenderStackDim extends RenderProxyBox {
  _RenderStackDim(this._color);

  Color get color => _color;
  Color _color;
  set color(Color value) {
    if (_color == value) return;
    final wasDimming = _color.a > 0;
    _color = value;
    // Dimming adds a layer; tell ancestors when it starts or stops.
    if (wasDimming != (value.a > 0)) markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  final LayerHandle<ColorFilterLayer> _layer = LayerHandle<ColorFilterLayer>();

  @override
  bool get alwaysNeedsCompositing => child != null && _color.a > 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (_color.a == 0) {
      _layer.layer = null;
      context.paintChild(child, offset);
      return;
    }
    _layer.layer = context.pushColorFilter(
      offset,
      ColorFilter.mode(_color, BlendMode.srcATop),
      (context, offset) => context.paintChild(child, offset),
      oldLayer: _layer.layer,
    );
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}

/// How much less height the stack gave this sheet than usual. Written by the
/// stack's layout just before it lays the sheet out.
class _SheetCollapse {
  double reduction = 0;
}

/// Gives a squeezed sheet's pages back the height the stack took away, so
/// they lay out at full size and never overflow, then clips them to the
/// smaller height, keeping the top. The surface around it shrinks with it.
///
/// Reading the reduction during layout is safe: it only changes along with the
/// height the sheet is given, which always lays this out again.
class _CollapsibleStack extends SingleChildRenderObjectWidget {
  const _CollapsibleStack({required this.collapse, super.child});

  final _SheetCollapse collapse;

  @override
  _RenderCollapse createRenderObject(BuildContext context) =>
      _RenderCollapse(collapse);

  @override
  void updateRenderObject(BuildContext context, _RenderCollapse renderObject) {
    renderObject.collapse = collapse;
  }
}

class _RenderCollapse extends RenderProxyBox {
  _RenderCollapse(this._collapse);

  _SheetCollapse get collapse => _collapse;
  _SheetCollapse _collapse;
  set collapse(_SheetCollapse value) {
    if (_collapse == value) return;
    _collapse = value;
    markNeedsLayout();
  }

  BoxConstraints _pageConstraints(BoxConstraints constraints) {
    final reduction = _collapse.reduction;
    final child = this.child;
    if (reduction == 0 || child == null) return constraints;
    final room = constraints.maxHeight + reduction;
    if (!constraints.hasTightHeight) {
      return constraints.copyWith(maxHeight: room);
    }
    // A surface that forces a height (e.g. IntrinsicHeight) leaves no room to
    // give back, so force the pages' own height instead.
    final height =
        math.min(child.getMaxIntrinsicHeight(constraints.maxWidth), room);
    return constraints.copyWith(minHeight: height, maxHeight: height);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    return constraints.constrain(
      child.getDryLayout(_pageConstraints(constraints)),
    );
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_pageConstraints(constraints), parentUsesSize: true);
    size = constraints.constrain(child.size);
  }

  bool get _clips => child != null && child!.size.height > size.height;

  final LayerHandle<ClipRectLayer> _clipLayer = LayerHandle<ClipRectLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_clips) {
      _clipLayer.layer = null;
      super.paint(context, offset);
      return;
    }
    _clipLayer.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      super.paint,
      oldLayer: _clipLayer.layer,
    );
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      _clips ? Offset.zero & size : null;

  @override
  void dispose() {
    _clipLayer.layer = null;
    super.dispose();
  }
}

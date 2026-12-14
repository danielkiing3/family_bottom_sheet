part of 'family_modal_route.dart';

const double _minFlingVelocity = 700.0;
const double _closeProgressThreshold = 0.5;

// How far the rubber band can stretch, and how stiff it is.
const double _overdragExtent = 300.0;
const double _overdragStiffness = 0.55;

/// Slides sheets up from the bottom to rest docked against the bottom edge or
/// floating in the middle, stacks them with the ones behind peeking out, and
/// handles dragging the front one closed and the rubber band.
class _SheetChrome<T> extends StatefulWidget {
  const _SheetChrome({
    required this.route,
    required this.style,
    required this.routeProgress,
    required this.sheets,
    required this.frontIndex,
  });

  final FamilyModalRoute<T> route;
  final FamilySheetStyle style;

  final double routeProgress;

  final List<_SheetView> sheets;

  /// Index of the front most sheet
  final int frontIndex;

  @override
  State<_SheetChrome<T>> createState() => _SheetChromeState<T>();
}

class _SheetChromeState<T> extends State<_SheetChrome<T>>
    with SingleTickerProviderStateMixin {
  /// Reaches [_RenderSheetStack], which keeps each sheet's travel.
  final GlobalKey _stackKey = GlobalKey();

  /// How far, in pixels, the sheet is stretched past where it can go.
  late final AnimationController _overdrag = AnimationController.unbounded(
    vsync: this,
  );

  /// The finger's travel behind [_overdrag], before the rubber band.
  double _rawOverdrag = 0;

  FamilyModalRoute<T> get _route => widget.route;

  _SheetEntry get _front => widget.sheets.elementAt(widget.frontIndex).entry;

  AnimationController get _controller =>
      _front.controller ?? _route._routeController!;

  double get _travel {
    final stack = _stackKey.currentContext?.findRenderObject();
    return stack is _RenderSheetStack ? stack.travelOf(widget.frontIndex) : 1;
  }

  bool get _dismissUnderway => _controller.status == AnimationStatus.reverse;

  bool _isUserGesture = false;
  bool _canClose = true;

  static double _rubberBand(double raw) {
    final stretched = _overdragExtent *
        (1 - (1 / (raw.abs() * _overdragStiffness / _overdragExtent + 1)));
    return raw.sign * stretched;
  }

  static double _unRubberBand(double stretched) {
    final fraction = (stretched.abs() / _overdragExtent).clamp(0.0, 0.99);
    final raw = (1 / (1 - fraction) - 1) * _overdragExtent / _overdragStiffness;
    return stretched.sign * raw;
  }

  void _handleDragStart() {
    // Read when the drag starts, so a guard that turns on mid-drag still lets
    // the sheet settle back open.
    _canClose = widget.style.enableDrag && _route.canUserDismiss;

    // Catch a stretch that's still springing back.
    _overdrag.stop();
    _rawOverdrag = _unRubberBand(_overdrag.value);
  }

  void _handleDragUpdate(double delta) {
    if (_dismissUnderway) return;

    if (delta != 0 && !_isUserGesture) {
      _isUserGesture = true;
      _route.navigator?.didStartUserGesture();
    }
    final height = _travel;
    var up = -delta;

    // The sheet itself moves first, and whatever is left stretches it.
    if (_canClose && _rawOverdrag == 0) {
      final next = _controller.value + up / height;
      if (next <= 1) {
        _controller.value = next;
        return;
      }
      _controller.value = 1;
      up = (next - 1) * height;
    }

    final raw = _rawOverdrag + up;
    if (_canClose && raw < 0) {
      _rawOverdrag = 0;
      _overdrag.value = 0;
      _controller.value += raw / height;
      return;
    }
    _rawOverdrag = raw;
    _overdrag.value = _rubberBand(raw);
  }

  void _handleDragEnd(double velocity, {bool willScroll = false}) {
    final hasMoved = _isUserGesture;
    _stopUserGesture();
    if (_dismissUnderway) return;

    if (!hasMoved) {
      _settleOpen();
      return;
    }

    if (_rawOverdrag != 0 || !_canClose) {
      _settleOpen(stretchVelocity: -velocity);
      return;
    }

    // In sheet progress per second, positive when opening.
    final progressVelocity = -velocity / _travel;

    final isClosing = !willScroll &&
        (velocity > _minFlingVelocity ||
            (_controller.value < _closeProgressThreshold &&
                velocity > -_minFlingVelocity));

    if (isClosing) {
      _route._closeSheet(_front, null, velocity: progressVelocity);
    } else {
      _controller.animateWithMotion(
        _route.motion,
        target: 1,
        velocity: willScroll ? 0 : progressVelocity,
      );
    }
  }

  void _handleDragCancel() {
    _stopUserGesture();
    if (!_dismissUnderway) _settleOpen();
  }

  void _settleOpen({double stretchVelocity = 0}) {
    _rawOverdrag = 0;
    if (_overdrag.value != 0) {
      _overdrag.animateWithMotion(
        _route.motion,
        target: 0,
        velocity: stretchVelocity,
      );
    }
    if (_controller.value < 1) {
      _controller.animateWithMotion(_route.motion, target: 1);
    }
  }

  void _stopUserGesture() {
    if (_isUserGesture) {
      _isUserGesture = false;
      _route.navigator?.didStopUserGesture();
    }
  }

  @override
  void didUpdateWidget(_SheetChrome<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.frontIndex != widget.frontIndex) {
      _overdrag.stop();
      _overdrag.value = 0;
      _rawOverdrag = 0;
    }
  }

  @override
  void dispose() {
    _stopUserGesture();
    _overdrag.dispose();
    super.dispose();
  }

  Widget _withDragToDismiss(Widget child) {
    // A sheet that can't close still takes drags, so it stretches and springs
    // back rather than feeling stuck.
    if (!widget.style.dragFromScroll) {
      return _VerticalDragDetector(
        onStart: (_) => _handleDragStart(),
        onUpdate: (details) => _handleDragUpdate(details.primaryDelta!),
        onEnd: (details) => _handleDragEnd(details.velocity.pixelsPerSecond.dy),
        onCancel: _handleDragCancel,
        child: child,
      );
    }

    return ScrollDragDetector(
      // While the sheet is partly dragged down, dragging up moves the sheet
      // rather than scrolling the list.
      scrollableCanMoveBack: _controller.value < 1 || _overdrag.value != 0,
      onVerticalDragStart: (_, __) => _handleDragStart(),
      onVerticalDragUpdate: (details, _) =>
          _handleDragUpdate(details.primaryDelta!),
      onVerticalDragEnd: (details, willScroll) => _handleDragEnd(
        details.velocity.pixelsPerSecond.dy,
        willScroll: willScroll,
      ),
      onVerticalDragCancel: _handleDragCancel,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final placement = style.placement;
    final safe =
        style.useSafeArea ? MediaQuery.paddingOf(context) : EdgeInsets.zero;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    final area = switch (placement) {
      FamilyDockedPlacement() =>
        EdgeInsets.only(top: safe.top, bottom: keyboard),
      FamilyFloatingPlacement(:final insetPadding) => insetPadding +
          EdgeInsets.fromLTRB(
            safe.left,
            safe.top,
            safe.right,
            math.max(safe.bottom, keyboard),
          ),
    };
    final floating = placement is FamilyFloatingPlacement;
    final sheets = widget.sheets;
    final stackStyle = _route.stackStyle;

    // The sheets are moved clear of the system insets and the keyboard here, so
    // their pages don't make room for them again.
    Widget unpadded(Widget child) => MediaQuery.removeViewInsets(
          context: context,
          removeBottom: true,
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            removeLeft: floating,
            removeRight: floating,
            removeBottom: floating,
            child: child,
          ),
        );

    return AnimatedBuilder(
      animation: _overdrag,
      builder: (context, _) => Semantics(
        scopesRoute: true,
        namesRoute: true,
        label: _route.semanticsLabel,
        explicitChildNodes: true,
        child: ClipRect(
          child: _withDragToDismiss(
            _SheetStack(
              key: _stackKey,
              routeProgress: widget.routeProgress,
              progress: [for (final sheet in sheets) sheet.progress],
              frontIndex: widget.frontIndex,
              overdrag: _overdrag.value,
              peek: stackStyle.peek,
              maxHeightFactor: style.maxHeightFactor,
              placement: placement,
              area: area,
              keyboardShrinksArea: keyboard > safe.bottom,
              entries: [for (final sheet in sheets) sheet.entry],
              children: [
                for (final (index, sheet) in sheets.indexed)
                  KeyedSubtree(
                    key: ObjectKey(sheet.entry),
                    child: _StackLayer(
                      depth: _depthOf(index, sheets),
                      isFront: index == widget.frontIndex,
                      style: stackStyle,
                      child: unpadded(sheet.child),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VerticalDragDetector extends StatelessWidget {
  const _VerticalDragDetector({
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    required this.onCancel,
    required this.child,
  });

  final GestureDragStartCallback onStart;
  final GestureDragUpdateCallback onUpdate;
  final GestureDragEndCallback onEnd;
  final GestureDragCancelCallback onCancel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      excludeFromSemantics: true,
      gestures: {
        VerticalDragGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<VerticalDragGestureRecognizer>(
          () => VerticalDragGestureRecognizer(debugOwner: this),
          (instance) => instance
            ..onStart = onStart
            ..onUpdate = onUpdate
            ..onEnd = onEnd
            ..onCancel = onCancel
            ..onlyAcceptDragOnThreshold = true,
        ),
      },
      child: child,
    );
  }
}

/// What a floating sheet remembers so its anchored edge stays still between
/// pages: the gap to that edge, and the screen width it was chosen for.
class _AnchorMemory {
  double? width;
  double? gapToAnchor;
}

/// How far down the area a sheet with [room] to spare sits, so the edge
/// [anchor] names stays still between pages.
double _anchoredOffset({
  required double room,
  required double width,
  required FamilyAnchor anchor,
  required bool keyboardShrinksArea,
  required _AnchorMemory memory,
}) {
  final spare = math.max(room, 0.0);
  final centred = spare / 2;

  // A new width (rotating, resizing sideways) makes the old position
  // meaningless.
  if (memory.width != width) {
    memory
      ..width = width
      ..gapToAnchor = centred;
  }

  final gapToAnchor = (memory.gapToAnchor ?? centred).clamp(centred, spare);

  // The keyboard is temporary, so don't remember where it pushed the sheet.
  if (!keyboardShrinksArea) memory.gapToAnchor = gapToAnchor;

  return switch (anchor) {
    FamilyAnchor.top => gapToAnchor,
    FamilyAnchor.center => centred,
    FamilyAnchor.bottom => spare - gapToAnchor,
  };
}

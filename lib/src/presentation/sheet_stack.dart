part of 'family_modal_route.dart';

/// Lays out the sheets of a [_SheetChrome], one child per sheet, bottom first.
///
/// See [_RenderSheetStack] for how they're sized and placed.
class _SheetStack extends MultiChildRenderObjectWidget {
  const _SheetStack({
    super.key,
    required this.routeProgress,
    required this.progress,
    required this.frontIndex,
    required this.overdrag,
    required this.peek,
    required this.maxHeightFactor,
    required this.placement,
    required this.area,
    required this.keyboardShrinksArea,
    required this.entries,
    super.children,
  });

  final double routeProgress;
  final List<double> progress;
  final int frontIndex;
  final double overdrag;
  final double peek;
  final double maxHeightFactor;
  final FamilySheetPlacement placement;
  final EdgeInsets area;
  final bool keyboardShrinksArea;
  final List<_SheetEntry> entries;

  @override
  _RenderSheetStack createRenderObject(BuildContext context) {
    return _RenderSheetStack(
      routeProgress: routeProgress,
      progress: progress,
      frontIndex: frontIndex,
      overdrag: overdrag,
      peek: peek,
      maxHeightFactor: maxHeightFactor,
      placement: placement,
      area: area,
      keyboardShrinksArea: keyboardShrinksArea,
      entries: entries,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSheetStack renderObject,
  ) {
    renderObject
      ..routeProgress = routeProgress
      ..progress = progress
      ..frontIndex = frontIndex
      ..overdrag = overdrag
      ..peek = peek
      ..maxHeightFactor = maxHeightFactor
      ..placement = placement
      ..area = area
      ..keyboardShrinksArea = keyboardShrinksArea
      ..entries = entries;
  }
}

class _SheetStackParentData extends ContainerBoxParentData<RenderBox> {}

/// Sizes and places every sheet: sliding each in from below the screen,
/// resting it docked or where its anchor puts it, and tucking the ones behind
/// [peek] above the sheet in front. Also measures each sheet's travel for the
/// drag ([travelOf]).
class _RenderSheetStack extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SheetStackParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SheetStackParentData> {
  /// How close to its cap a sheet can be and still count as squeezed, to
  /// ignore rounding.
  static const double _pixelTolerance = 0.5;

  _RenderSheetStack({
    required double routeProgress,
    required List<double> progress,
    required int frontIndex,
    required double overdrag,
    required double peek,
    required double maxHeightFactor,
    required FamilySheetPlacement placement,
    required EdgeInsets area,
    required bool keyboardShrinksArea,
    required List<_SheetEntry> entries,
  })  : _routeProgress = routeProgress,
        _progress = progress,
        _frontIndex = frontIndex,
        _overdrag = overdrag,
        _peek = peek,
        _maxHeightFactor = maxHeightFactor,
        _placement = placement,
        _area = area,
        _keyboardShrinksArea = keyboardShrinksArea,
        _entries = entries;

  double get routeProgress => _routeProgress;
  double _routeProgress;
  set routeProgress(double value) {
    if (_routeProgress == value) return;
    _routeProgress = value;
    markNeedsLayout();
  }

  List<double> get progress => _progress;
  List<double> _progress;
  set progress(List<double> value) {
    if (listEquals(_progress, value)) return;
    _progress = value;
    markNeedsLayout();
  }

  int get frontIndex => _frontIndex;
  int _frontIndex;
  set frontIndex(int value) {
    if (_frontIndex == value) return;
    _frontIndex = value;
    markNeedsLayout();
  }

  double get overdrag => _overdrag;
  double _overdrag;
  set overdrag(double value) {
    if (_overdrag == value) return;
    _overdrag = value;
    markNeedsLayout();
  }

  double get peek => _peek;
  double _peek;
  set peek(double value) {
    if (_peek == value) return;
    _peek = value;
    markNeedsLayout();
  }

  double get maxHeightFactor => _maxHeightFactor;
  double _maxHeightFactor;
  set maxHeightFactor(double value) {
    if (_maxHeightFactor == value) return;
    _maxHeightFactor = value;
    markNeedsLayout();
  }

  FamilySheetPlacement get placement => _placement;
  FamilySheetPlacement _placement;
  set placement(FamilySheetPlacement value) {
    if (_placement == value) return;
    _placement = value;
    markNeedsLayout();
  }

  EdgeInsets get area => _area;
  EdgeInsets _area;
  set area(EdgeInsets value) {
    if (_area == value) return;
    _area = value;
    markNeedsLayout();
  }

  bool get keyboardShrinksArea => _keyboardShrinksArea;
  bool _keyboardShrinksArea;
  set keyboardShrinksArea(bool value) {
    if (_keyboardShrinksArea == value) return;
    _keyboardShrinksArea = value;
    markNeedsLayout();
  }

  List<_SheetEntry> get entries => _entries;
  List<_SheetEntry> _entries;
  set entries(List<_SheetEntry> value) {
    if (listEquals(_entries, value)) return;
    _entries = value;
    markNeedsLayout();
  }

  List<double> _travels = const [];

  /// How many pixels the sheet at [index] moves between fully open and fully
  /// closed, from the last layout, or 1 before the first one. The drag divides
  /// by it to turn finger movement into progress.
  double travelOf(int index) => _travels.elementAtOrNull(index) ?? 1;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SheetStackParentData) {
      child.parentData = _SheetStackParentData();
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;

  @override
  double computeMinIntrinsicHeight(double width) => 0;

  @override
  double computeMaxIntrinsicHeight(double width) => 0;

  /// Where a closed sheet sits: just below the screen.
  double get _belowScreen => size.height;

  @override
  void performLayout() {
    size = constraints.biggest;
    final children = getChildrenAsList();
    assert(
      children.length == _progress.length && children.length == _entries.length,
      'Every sheet needs a child, a progress and an entry.',
    );

    final areaSize = _area.deflateSize(size);
    final width = math.min(math.max(0.0, areaSize.width), _placement.maxWidth);
    final sheetConstraints = BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: math.max(0.0, areaSize.height) * _maxHeightFactor,
    );

    final restingTops = _layoutSheets(children, sheetConstraints, areaSize);
    final tops = _currentTops(restingTops);

    final highestTop = tops.fold(_belowScreen, math.min);
    final stackTravel = math.max(_belowScreen - highestTop, 1.0);
    _travels = [
      for (var i = 0; i < children.length; i++)
        // The first sheet drags the route, and with it the whole stack.
        i == 0 ? stackTravel : math.max(_belowScreen - restingTops[i], 1.0),
    ];

    // The route slides the whole stack in and out together.
    final drop = stackTravel * (1 - _routeProgress);
    final left = _area.left + (areaSize.width - width) / 2;
    for (var i = 0; i < children.length; i++) {
      final stretch = i == _frontIndex ? _overdrag : 0.0;
      (children[i].parentData! as _SheetStackParentData).offset =
          Offset(left, tops[i] + drop - stretch);
    }
  }

  /// Lays out each sheet, front first so each knows the height in front of
  /// it, and returns where each one rests.
  List<double> _layoutSheets(
    List<RenderBox> children,
    BoxConstraints sheetConstraints,
    Size areaSize,
  ) {
    final room = sheetConstraints.maxHeight;
    final restingTops = List.filled(children.length, 0.0);
    double? frontHeight;
    for (var i = children.length - 1; i >= 0; i--) {
      final entry = _entries[i];

      // Behind a shorter sheet, shrink toward its height plus peek, so it
      // tucks in.
      var cap = room;
      if (frontHeight != null) {
        final target = frontHeight + _peek;
        final start = math.max(entry.naturalHeight ?? room, target);
        cap = math.min(start + (target - start) * _progress[i + 1], room);
      }
      entry.collapse.reduction = room - cap;

      final child = children[i];
      child.layout(
        sheetConstraints.copyWith(maxHeight: cap),
        parentUsesSize: true,
      );
      final height = child.size.height;
      final isSqueezed = cap < room && height >= cap - _pixelTolerance;
      if (!isSqueezed) entry.naturalHeight = height;
      frontHeight = height;

      // Rest by its own height, so being squeezed doesn't move it.
      restingTops[i] =
          _restingTop(entry.naturalHeight ?? height, areaSize, entry);
    }
    return restingTops;
  }

  double _restingTop(double height, Size areaSize, _SheetEntry entry) {
    return switch (_placement) {
      FamilyDockedPlacement() => size.height - _area.bottom - height,
      FamilyFloatingPlacement(:final anchor) => _area.top +
          _anchoredOffset(
            room: areaSize.height - height,
            width: size.width,
            anchor: anchor,
            keyboardShrinksArea: _keyboardShrinksArea,
            memory: entry.anchorMemory,
          ),
    };
  }

  /// Where each sheet's top is right now. Each slides up from below the screen
  /// by its own progress. A sheet behind also rises to peek above where the
  /// one in front rests, by as much as that one has come in. It aims at where
  /// the one in front rests, not where it is, so dragging the front sheet
  /// doesn't pull it along.
  List<double> _currentTops(List<double> restingTops) {
    final count = restingTops.length;
    final tops = List.filled(count, 0.0);
    var frontRestingTop = 0.0;
    for (var i = count - 1; i >= 0; i--) {
      final restingTop = restingTops[i];
      final slidIn = _belowScreen + (restingTop - _belowScreen) * _progress[i];
      if (i == count - 1) {
        tops[i] = slidIn;
        frontRestingTop = restingTop;
      } else {
        final frontProgress = _progress[i + 1];
        final peekTop = frontRestingTop - _peek;
        tops[i] = slidIn + (peekTop - slidIn) * frontProgress;
        frontRestingTop = restingTop + (peekTop - restingTop) * frontProgress;
      }
    }
    return tops;
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

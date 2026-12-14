import 'dart:math' as math;

import 'package:family_bottom_sheet/family_bottom_sheet.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BuildContext hostContext;

  Widget app(WidgetTester tester, {Size size = const Size(400, 800)}) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return WidgetsApp(
      color: const Color(0xFF000000),
      onGenerateRoute: (settings) => PageRouteBuilder<void>(
        settings: settings,
        pageBuilder: (context, _, __) {
          hostContext = context;
          return const SizedBox.expand();
        },
      ),
    );
  }

  FamilyPageStackState stackOf(WidgetTester tester, String text) =>
      FamilyModalSheet.of(tester.element(find.text(text)));

  Future<void> tapCounter(WidgetTester tester, String label) async {
    await tester.tap(find.textContaining('$label:'));
    await tester.pump();
  }

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(400, 800),
    FamilyPresentationStyle? presentation,
    FamilyBarrierDismiss? barrierDismiss,
  }) async {
    _Counter.inits.clear();
    await tester.pumpWidget(app(tester, size: size));
    FamilyModalSheet.show<void>(
      context: hostContext,
      presentation: presentation,
      barrierDismiss: barrierDismiss,
      surfaceBuilder: (_, child) => child,
      builder: (_) => const _Counter('A1', height: 300),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pushStacked(WidgetTester tester, String from, String label) {
    stackOf(tester, from).pushPage<void>(
      _Counter(label, height: 200),
      style: FamilyPushStyle.stacked,
    );
    return tester.pumpAndSettle();
  }

  testWidgets('frame and stacked pushes mix in one history', (tester) async {
    await open(tester);
    await tapCounter(tester, 'A1');
    stackOf(tester, 'A1: 1').pushPage<void>(const _Counter('A2', height: 300));
    await tester.pumpAndSettle();
    await tapCounter(tester, 'A2');

    await pushStacked(tester, 'A2: 1', 'B1');
    stackOf(tester, 'B1: 0').pushPage<void>(const _Counter('B2', height: 200));
    await tester.pumpAndSettle();
    expect(find.text('B2: 0'), findsOneWidget);
    expect(find.text('A2: 1'), findsOneWidget, reason: 'A peeks behind');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('B1: 0'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('B1'), findsNothing);
    expect(find.text('A2: 1'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('A1: 1'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('A1'), findsNothing);
    expect(_Counter.inits, {'A1': 1, 'A2': 1, 'B1': 1, 'B2': 1});
  });

  testWidgets('the sheet behind peeks one step above the front sheet', (
    tester,
  ) async {
    await open(tester);
    await pushStacked(tester, 'A1: 0', 'B1');

    final front = tester.getRect(find.byKey(const ValueKey('B1')));
    final behind = tester.getRect(find.byKey(const ValueKey('A1')));
    expect(behind.top, moreOrLessEquals(front.top - 16));
    expect(behind.width, lessThan(front.width), reason: 'scaled down');
  });

  group('the sheet behind follows where the front sheet rests', () {
    double topOf(WidgetTester tester, String label) =>
        tester.getRect(find.byKey(ValueKey(label))).top;

    testWidgets('a push moves it one way, without a dip', (tester) async {
      await open(tester);
      final start = topOf(tester, 'A1');
      stackOf(tester, 'A1: 0').pushPage<void>(
        const _Counter('B1', height: 200),
        style: FamilyPushStyle.stacked,
      );

      final tops = [start];
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 16));
        tops.add(topOf(tester, 'A1'));
      }

      final end = tops.last;
      expect(end, moreOrLessEquals(topOf(tester, 'B1') - 16));
      for (final (i, top) in tops.indexed.skip(1)) {
        final before = tops.elementAt(i - 1);
        expect(
          (top - before) * (end - start),
          greaterThanOrEqualTo(-0.01),
          reason: 'frame $i turned back',
        );
      }
    });

    testWidgets('dragging the front sheet down leaves it in place', (
      tester,
    ) async {
      await open(tester);
      await pushStacked(tester, 'A1: 0', 'B1');
      final behind = topOf(tester, 'A1');
      final front = topOf(tester, 'B1');

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('B1'))),
      );
      for (var moved = 0; moved < 120; moved += 20) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump();
      }

      expect(topOf(tester, 'B1'), greaterThan(front + 60));
      expect(
        topOf(tester, 'A1'),
        lessThanOrEqualTo(behind + 0.01),
        reason: 'it eases back to its own spot, not down with the front',
      );
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('stretching the front sheet up leaves it in place', (
      tester,
    ) async {
      await open(tester);
      await pushStacked(tester, 'A1: 0', 'B1');
      final behind = topOf(tester, 'A1');
      final front = topOf(tester, 'B1');

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('B1'))),
      );
      for (var moved = 0; moved < 120; moved += 20) {
        await gesture.moveBy(const Offset(0, -20));
        await tester.pump();
      }

      expect(topOf(tester, 'B1'), lessThan(front - 10));
      expect(topOf(tester, 'A1'), moreOrLessEquals(behind));
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('closing the route moves the stack as one', (tester) async {
      await open(tester, barrierDismiss: FamilyBarrierDismiss.all);
      await pushStacked(tester, 'A1: 0', 'B1');

      await tester.tapAt(const Offset(200, 20));
      await tester.pump();
      while (find.byKey(const ValueKey('B1')).evaluate().isNotEmpty &&
          tester.binding.hasScheduledFrame) {
        expect(
          topOf(tester, 'A1'),
          moreOrLessEquals(topOf(tester, 'B1') - 16),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(find.textContaining('A1'), findsNothing);
    });
  });

  group('a taller sheet behind tucks in behind the front one', () {
    // What shows of a sheet: the box its page stack is clipped to, which
    // is the whole sheet here since the surface adds nothing.
    Rect visibleRectOf(WidgetTester tester, String label) {
      final stack = find.ancestor(
        of: find.byKey(ValueKey(label)),
        matching: find.byType(FamilyPageStack),
      );
      final box = tester.renderObject<RenderBox>(stack).parent! as RenderBox;
      return MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
    }

    for (final (name, presentation) in [
      ('docked', const FamilyPresentationStyle.sheet()),
      (
        'floating',
        const FamilyPresentationStyle.sheet(
          placement: FamilySheetPlacement.floating(),
        ),
      ),
    ]) {
      testWidgets('$name: its bottom stays behind the front sheet', (
        tester,
      ) async {
        await open(
          tester,
          size: const Size(1024, 768),
          presentation: presentation,
        );
        await pushStacked(tester, 'A1: 0', 'B1');

        final behind = visibleRectOf(tester, 'A1');
        final front = visibleRectOf(tester, 'B1');
        expect(behind.top, moreOrLessEquals(front.top - 16));
        expect(behind.bottom, lessThanOrEqualTo(front.bottom + 0.01));
        expect(tester.takeException(), isNull, reason: 'no overflow');
      });
    }

    testWidgets('it shrinks steadily and grows back with its state', (
      tester,
    ) async {
      await open(tester);
      await tapCounter(tester, 'A1');
      final natural = visibleRectOf(tester, 'A1').height;

      stackOf(tester, 'A1: 1').pushPage<void>(
        const _Counter('B1', height: 200),
        style: FamilyPushStyle.stacked,
      );
      final heights = [natural];
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 16));
        heights.add(visibleRectOf(tester, 'A1').height);
      }
      for (final (i, height) in heights.indexed.skip(1)) {
        expect(
          height,
          lessThanOrEqualTo(heights.elementAt(i - 1) + 0.01),
          reason: 'frame $i grew',
        );
      }
      expect(heights.last, lessThan(natural - 50));

      stackOf(tester, 'B1: 0').popPage();
      await tester.pumpAndSettle();
      expect(visibleRectOf(tester, 'A1').height, moreOrLessEquals(natural));
      expect(find.text('A1: 1'), findsOneWidget);
      expect(_Counter.inits, {'A1': 1, 'B1': 1});
    });

    testWidgets('dragging the front sheet down lets it grow back', (
      tester,
    ) async {
      await open(tester);
      final natural = visibleRectOf(tester, 'A1').height;
      await pushStacked(tester, 'A1: 0', 'B1');
      final collapsed = visibleRectOf(tester, 'A1').height;

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('B1'))),
      );
      for (var moved = 0; moved < 120; moved += 20) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump();
      }

      final dragged = visibleRectOf(tester, 'A1').height;
      expect(dragged, greaterThan(collapsed + 10));
      expect(dragged, lessThan(natural));
      await gesture.up();
      await tester.pumpAndSettle();
    });

    Future<void> openWithSurface(
      WidgetTester tester,
      FamilySurfaceBuilder surfaceBuilder,
    ) async {
      _Counter.inits.clear();
      await tester.pumpWidget(app(tester, size: const Size(1024, 768)));
      FamilyModalSheet.show<void>(
        context: hostContext,
        presentation: const FamilyPresentationStyle.sheet(
          placement: FamilySheetPlacement.floating(),
        ),
        surfaceBuilder: surfaceBuilder,
        builder: (_) => const _Counter('A1', height: 300),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('an IntrinsicHeight surface collapses too', (tester) async {
      await openWithSurface(
        tester,
        (_, child) => IntrinsicHeight(
          child: Padding(padding: const EdgeInsets.all(8), child: child),
        ),
      );
      final natural = visibleRectOf(tester, 'A1').height;
      await pushStacked(tester, 'A1: 0', 'B1');

      final behind = visibleRectOf(tester, 'A1');
      final front = visibleRectOf(tester, 'B1');
      expect(behind.height, lessThan(natural - 50));
      expect(behind.bottom, lessThanOrEqualTo(front.bottom + 0.01));
      expect(tester.takeException(), isNull, reason: 'no overflow, no warning');
      expect(
        tester.getSize(find.byKey(const ValueKey('A1'))).height,
        moreOrLessEquals(300),
        reason: 'the page keeps its own height',
      );
    });

    testWidgets('a surface that keeps its tallest size still tucks in', (
      tester,
    ) async {
      await openWithSurface(tester, (_, child) => _NeverShrink(child: child));
      await pushStacked(tester, 'A1: 0', 'B1');
      Rect surfaceOf(String label) => tester.getRect(
            find.ancestor(
              of: find.byKey(ValueKey(label)),
              matching: find.byType(_NeverShrink),
            ),
          );

      final settled = surfaceOf('A1');
      expect(settled.bottom, lessThanOrEqualTo(surfaceOf('B1').bottom + 0.01));
      for (var i = 0; i < 30; i++) {
        tester.binding.scheduleFrame();
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(surfaceOf('A1'), settled, reason: 'never drifts');
      expect(tester.takeException(), isNull);
    });

    Future<void> openWith(WidgetTester tester, Widget page) async {
      _Counter.inits.clear();
      await tester.pumpWidget(app(tester));
      FamilyModalSheet.show<void>(
        context: hostContext,
        surfaceBuilder: (_, child) => child,
        builder: (_) => page,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('its pages are never laid out again', (tester) async {
      _CountLayouts.counts.clear();
      await openWith(
        tester,
        const _CountLayouts('A1', child: _Counter('A1', height: 300)),
      );
      final before = _CountLayouts.counts['A1'];

      await pushStacked(tester, 'A1: 0', 'B1');
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('B1'))),
      );
      for (var moved = 0; moved < 60; moved += 20) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();
      stackOf(tester, 'B1: 0').popPage();
      await tester.pumpAndSettle();

      expect(_CountLayouts.counts['A1'], before);
    });

    testWidgets('it follows the front sheet shrinking after layout', (
      tester,
    ) async {
      final frontHeight = ValueNotifier<double>(250);
      addTearDown(frontHeight.dispose);
      await openWith(tester, const _Counter('A1', height: 400));
      stackOf(tester, 'A1: 0').pushPage<void>(
        _Resizable('B1', height: frontHeight),
        style: FamilyPushStyle.stacked,
      );
      await tester.pumpAndSettle();

      frontHeight.value = 120;
      await tester.pump();

      final behind = visibleRectOf(tester, 'A1');
      final front = visibleRectOf(tester, 'B1');
      expect(front.height, moreOrLessEquals(120));
      expect(behind.top, moreOrLessEquals(front.top - 16));
      expect(behind.bottom, lessThanOrEqualTo(front.bottom + 0.01));
    });

    testWidgets('it stays tucked in when it grows while covered', (
      tester,
    ) async {
      final behindHeight = ValueNotifier<double>(300);
      addTearDown(behindHeight.dispose);
      await openWith(tester, _Resizable('A1', height: behindHeight));
      stackOf(tester, 'A1').pushPage<void>(
        const _Counter('B1', height: 200),
        style: FamilyPushStyle.stacked,
      );
      await tester.pumpAndSettle();

      behindHeight.value = 500;
      await tester.pump();
      expect(
        visibleRectOf(tester, 'A1').bottom,
        lessThanOrEqualTo(visibleRectOf(tester, 'B1').bottom + 0.01),
      );

      stackOf(tester, 'B1: 0').popPage();
      await tester.pumpAndSettle();
      expect(visibleRectOf(tester, 'A1').height, moreOrLessEquals(500));
    });

    testWidgets('a shorter sheet behind keeps its height', (tester) async {
      await open(tester);
      await pushStacked(tester, 'A1: 0', 'B1');
      final natural = visibleRectOf(tester, 'B1').height;

      stackOf(tester, 'B1: 0').pushPage<void>(
        const _Counter('C1', height: 400),
        style: FamilyPushStyle.stacked,
      );
      await tester.pumpAndSettle();

      final scale = 1 - 0.05;
      expect(visibleRectOf(tester, 'B1').height,
          moreOrLessEquals(natural * scale));
    });
  });

  testWidgets('a stacked push returns what its sheet closes with', (
    tester,
  ) async {
    await open(tester);
    final result = stackOf(tester, 'A1: 0').pushPage<String>(
      const _Counter('B1', height: 200),
      style: FamilyPushStyle.stacked,
    );
    await tester.pumpAndSettle();

    stackOf(tester, 'B1: 0').popPage('picked');
    await tester.pumpAndSettle();

    expect(await result, 'picked');
    expect(find.text('A1: 0'), findsOneWidget);
  });

  testWidgets('sheets past maxVisibleBehind fade out but keep their state', (
    tester,
  ) async {
    await open(tester);
    await tapCounter(tester, 'A1');
    await pushStacked(tester, 'A1: 1', 'B1');
    await pushStacked(tester, 'B1: 0', 'C1');
    await pushStacked(tester, 'C1: 0', 'D1');

    double opacityOf(String text) => tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text(text), matching: find.byType(Opacity))
              .first,
        )
        .opacity;

    expect(opacityOf('A1: 1'), 0);
    expect(opacityOf('B1: 0'), 1);
    expect(opacityOf('C1: 0'), 1);

    for (var i = 0; i < 3; i++) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    expect(find.text('A1: 1'), findsOneWidget);
    expect(opacityOf('A1: 1'), 1);
  });

  testWidgets('dragging the front sheet closes only that sheet', (
    tester,
  ) async {
    await open(tester);
    await pushStacked(tester, 'A1: 0', 'B1');

    await tester.fling(find.text('B1: 0'), const Offset(0, 300), 1500);
    await tester.pumpAndSettle();

    expect(find.textContaining('B1'), findsNothing);
    expect(find.text('A1: 0'), findsOneWidget);
  });

  testWidgets('tapping outside closes the front sheet by default', (
    tester,
  ) async {
    await open(tester);
    await pushStacked(tester, 'A1: 0', 'B1');

    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.textContaining('B1'), findsNothing);
    expect(find.text('A1: 0'), findsOneWidget);

    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.textContaining('A1'), findsNothing);
  });

  testWidgets('tapping outside closes every sheet with all', (tester) async {
    await open(tester, barrierDismiss: FamilyBarrierDismiss.all);
    await pushStacked(tester, 'A1: 0', 'B1');

    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.textContaining('A1'), findsNothing);
    expect(find.textContaining('B1'), findsNothing);
  });

  testWidgets('floating sheets stack with the one behind peeking above', (
    tester,
  ) async {
    await open(
      tester,
      size: const Size(1024, 768),
      presentation: const FamilyPresentationStyle.sheet(
        placement: FamilySheetPlacement.floating(),
      ),
    );
    await pushStacked(tester, 'A1: 0', 'B1');

    final front = tester.getRect(find.byKey(const ValueKey('B1')));
    final behind = tester.getRect(find.byKey(const ValueKey('A1')));
    expect(front.center.dx, moreOrLessEquals(512));
    expect(behind.top, moreOrLessEquals(front.top - 16));
  });

  testWidgets('adaptive switches a stack of three and keeps every state', (
    tester,
  ) async {
    await open(
      tester,
      presentation: const FamilyPresentationStyle.adaptive(),
    );
    await tapCounter(tester, 'A1');
    await pushStacked(tester, 'A1: 1', 'B1');
    await tapCounter(tester, 'B1');
    await pushStacked(tester, 'B1: 1', 'C1');
    await tapCounter(tester, 'C1');

    tester.view.physicalSize = const Size(1024, 768);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(const ValueKey('C1'))).center.dx,
      moreOrLessEquals(512),
    );
    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();

    expect(find.text('C1: 1'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('B1: 1'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('A1: 1'), findsOneWidget);
    expect(_Counter.inits, {'A1': 1, 'B1': 1, 'C1': 1});
  });

  testWidgets('canUserDismiss blocks the whole stack', (tester) async {
    _Counter.inits.clear();
    await tester.pumpWidget(app(tester));
    final route = _GuardedRoute(
      builder: (_) => const _Counter('A1', height: 300),
    );
    Navigator.of(hostContext).push(route);
    await tester.pumpAndSettle();
    await pushStacked(tester, 'A1: 0', 'B1');
    route.setBlocked(true);
    await tester.pump();

    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.fling(find.text('B1: 0'), const Offset(0, 300), 1500);
    await tester.pumpAndSettle();
    expect(find.text('B1: 0'), findsOneWidget);

    route.setBlocked(false);
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('B1'), findsNothing);
    expect(find.text('A1: 0'), findsOneWidget);
  });
}

class _Counter extends StatefulWidget {
  const _Counter(this.label, {required this.height});

  static final Map<String, int> inits = {};

  final String label;
  final double height;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _Counter.inits.update(widget.label, (n) => n + 1, ifAbsent: () => 1);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: ValueKey(widget.label),
      height: widget.height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _count++),
        child: Text('${widget.label}: $_count'),
      ),
    );
  }
}

class _GuardedRoute extends FamilyModalRoute<void> {
  _GuardedRoute({required super.builder}) : super(surfaceBuilder: _plain);

  static Widget _plain(BuildContext context, Widget child) => child;

  bool _blocked = false;

  void setBlocked(bool blocked) {
    _blocked = blocked;
    changedInternalState();
  }

  @override
  bool get canUserDismiss => !_blocked;
}

/// A surface that never gets shorter than the tallest its child has been.
class _NeverShrink extends SingleChildRenderObjectWidget {
  const _NeverShrink({super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderNeverShrink();
}

class _RenderNeverShrink extends RenderProxyBox {
  double _tallest = 0;

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(constraints.loosen(), parentUsesSize: true);
    _tallest = math.max(_tallest, child.size.height);
    size = constraints.constrain(Size(child.size.width, _tallest));
  }
}

class _CountLayouts extends SingleChildRenderObjectWidget {
  const _CountLayouts(this.label, {super.child});

  static final Map<String, int> counts = {};

  final String label;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCountLayouts(label);
}

class _RenderCountLayouts extends RenderProxyBox {
  _RenderCountLayouts(this.label);

  final String label;

  @override
  void performLayout() {
    _CountLayouts.counts.update(label, (n) => n + 1, ifAbsent: () => 1);
    super.performLayout();
  }
}

class _Resizable extends StatelessWidget {
  const _Resizable(this.label, {required this.height});

  final String label;
  final ValueListenable<double> height;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: height,
      builder: (context, height, _) => SizedBox(
        key: ValueKey(label),
        height: height,
        child: Text(label),
      ),
    );
  }
}

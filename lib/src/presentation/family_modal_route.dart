import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:scroll_drag_detector/scroll_drag_detector.dart';

import '../motion/family_motion.dart';
import '../page_stack/family_page_stack.dart';
import '../page_stack/family_page_transitions.dart';
import '../page_stack/family_stack_host.dart';
import 'family_presentation.dart';
import 'family_presentation_style.dart';
import 'family_stack_style.dart';

part 'sheet_chrome.dart';
part 'sheet_stack.dart';
part 'stack_layer.dart';

/// The modal route behind [FamilyModalSheet.show]. It shows a
/// [FamilyPageStack] as a sheet docked to the bottom edge or floating in the
/// middle.
///
/// With [FamilyPresentationStyle.adaptive] or [FamilyPresentationStyle.resolve]
/// it picks the placement on every layout, so resizing the window or rotating
/// the device moves the sheet live, even mid-drag.
///
/// Pages pushed with [FamilyPushStyle.stacked] open as new sheets on top,
/// each with its own pages, with the sheets behind peeking out (see
/// [stackStyle]).
///
/// Prefer [FamilyModalSheet.show]. Subclass this route to override
/// [canUserDismiss].
class FamilyModalRoute<T> extends PopupRoute<T> {
  FamilyModalRoute({
    required this.builder,
    this.presentation = const FamilySheetStyle(),
    this.surfaceBuilder,
    this.pageTransitionBuilder,
    this.pageMotion,
    this.capturedThemes,
    Color? barrierColor = const Color(0x8A000000),
    this.isDismissible = true,
    this.barrierLabel,
    this.anchorPoint,
    this.semanticsLabel,
    this.stackStyle = const FamilyStackStyle(),
    this.barrierDismiss = FamilyBarrierDismiss.top,
    super.settings,
  }) : _barrierColor = barrierColor;

  /// Builds the first page.
  final WidgetBuilder builder;

  /// A sheet, adaptive, or your own rule.
  final FamilyPresentationStyle presentation;

  /// Wraps the page stack in your surface. Defaults to [defaultFamilySurface].
  final FamilySurfaceBuilder? surfaceBuilder;

  /// Builds the transition for each page.
  ///
  /// {@macro family_bottom_sheet.page_transition_builder}
  final FamilyPageTransitionBuilder? pageTransitionBuilder;

  /// How pages move into each other, and the size change between them.
  final FamilyMotion? pageMotion;

  final CapturedThemes? capturedThemes;

  /// Whether tapping the barrier closes the route, when [canUserDismiss].
  final bool isDismissible;

  final Offset? anchorPoint;

  /// Announced by screen readers when the route opens.
  final String? semanticsLabel;

  /// How stacked sheets look behind the one in front.
  final FamilyStackStyle stackStyle;

  /// What tapping outside closes when sheets are stacked.
  final FamilyBarrierDismiss barrierDismiss;

  final Color? _barrierColor;

  /// Every sheet, the first one at the bottom. The first moves with the
  /// route's own animation; the ones stacked on it have their own.
  late final List<_SheetEntry> _sheets = [
    _SheetEntry(page: Builder(builder: builder)),
  ];
  final ValueNotifier<int> _sheetsChanged = ValueNotifier<int>(0);
  late final FamilyStackHost _host = _RouteStackHost(this);

  /// How many sheets are open, the first one included.
  int get sheetCount => _sheets.where((sheet) => !sheet.isLeaving).length;

  _SheetEntry get _activeSheet =>
      _sheets.lastWhere((sheet) => !sheet.isLeaving);

  Future<Object?> _pushSheet(Widget page) {
    final entry = _SheetEntry(
      page: page,
      controller: AnimationController(vsync: navigator!),
    );
    _sheets.add(entry);
    _sheetsChanged.value++;
    entry.controller!.animateWithMotion(motion, target: 1);
    return entry.result.future;
  }

  /// Closes [entry] with [result], carrying [velocity] (sheet progress per
  /// second, negative when closing) into its close animation. The first
  /// sheet closes the whole route.
  void _closeSheet(_SheetEntry entry, Object? result, {double velocity = 0}) {
    if (entry.isFirst) {
      if (!isCurrent) return;
      _popVelocity = velocity;
      navigator?.pop(result as T?);
      return;
    }
    if (entry.isLeaving) return;
    entry.isLeaving = true;
    entry.result.complete(result);
    _sheetsChanged.value++;
    entry.controller!
        .animateWithMotion(motion, target: 0, velocity: velocity)
        .whenCompleteOrCancel(() {
      if (!_sheets.remove(entry)) return;
      entry.controller!.dispose();
      _sheetsChanged.value++;
    });
  }

  void _dismissFromBarrier() {
    if (barrierDismiss == FamilyBarrierDismiss.all || sheetCount <= 1) {
      navigator?.pop();
    } else {
      _closeSheet(_activeSheet, null);
    }
  }

  @override
  void dispose() {
    for (final sheet in _sheets) {
      if (!sheet.result.isCompleted) sheet.result.complete();
      sheet.controller?.dispose();
    }
    _sheetsChanged.dispose();
    super.dispose();
  }

  /// Whether the user can close the route right now, by tapping the barrier,
  /// dragging it away, or going back. Going back to an earlier page is
  /// blocked too.
  ///
  /// Override it to block closing while something can't be interrupted, e.g. a
  /// payment in flight, and call [changedInternalState] when it changes so the
  /// barrier updates. Closing from code with [Navigator.pop] still works.
  bool get canUserDismiss => true;

  /// The presentation showing right now. With an adaptive or resolved
  /// [presentation] it changes as the screen does.
  FamilySheetStyle get currentPresentation => _current;
  late FamilySheetStyle _current;

  double _popVelocity = 0;

  AnimationController? get _routeController => controller;

  FamilyMotion get motion => _current.motion;

  FamilySheetStyle _resolve(BuildContext context) =>
      _resolveStyle(presentation, context);

  // Turns any presentation into the one sheet to show right now. A resolve's
  // rule can return adaptive or another resolve, so its answer is resolved
  // again.
  FamilySheetStyle _resolveStyle(
    FamilyPresentationStyle style,
    BuildContext context, {
    int depth = 0,
  }) {
    if (depth > _maxResolveDepth) {
      if (_hasReportedResolveLoop) return const FamilySheetStyle();
      _hasReportedResolveLoop = true;
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: FlutterError.fromParts([
            ErrorSummary(
              'A FamilyPresentationStyle.resolve rule kept returning other '
              'resolves.',
            ),
            ErrorDescription(
              'It was resolved $_maxResolveDepth times without reaching a '
              'sheet, so it most likely returns itself. A docked sheet is '
              'shown instead.',
            ),
            ErrorHint(
              'Make the rule return FamilyPresentationStyle.sheet or '
              'FamilyPresentationStyle.adaptive.',
            ),
          ]),
          library: 'family_bottom_sheet',
        ),
      );
      return const FamilySheetStyle();
    }
    return switch (style) {
      final FamilyAdaptiveStyle adaptive =>
        adaptive.sheetFor(MediaQuery.maybeSizeOf(context)?.width ?? 0),
      final FamilyResolvedStyle resolved => _resolveStyle(
          resolved.resolve(context),
          context,
          depth: depth + 1,
        ),
      final FamilySheetStyle sheet => sheet,
    };
  }

  // Far more nested resolves than any real rule needs.
  static const int _maxResolveDepth = 16;
  bool _hasReportedResolveLoop = false;

  @override
  void install() {
    // Motion is read while the controller is created, so decide first, from
    // the navigator's context until the route has its own.
    _current = _resolve(navigator!.context);
    super.install();
  }

  @override
  Color? get barrierColor => _barrierColor;

  @override
  bool get barrierDismissible => isDismissible && canUserDismiss;

  // Back must respect the guard even on a single page, where no page stack
  // is in the way.
  @override
  RoutePopDisposition get popDisposition =>
      canUserDismiss ? super.popDisposition : RoutePopDisposition.doNotPop;

  @override
  final String? barrierLabel;

  @override
  Duration get transitionDuration => switch (motion) {
        SpringFamilyMotion(:final duration) => duration,
        CurvedFamilyMotion(:final duration) => duration,
      };

  @override
  Simulation? createSimulation({required bool forward}) {
    final velocity = forward ? 0.0 : _popVelocity;
    _popVelocity = 0;
    return motion.simulate(
      from: controller!.value,
      to: forward ? 1 : 0,
      velocity: velocity,
    );
  }

  /// Pops the route, carrying [velocity] (in route progress per second, so
  /// negative when closing) into the close animation.
  void popWithVelocity(double velocity) {
    if (!isCurrent) return;
    _popVelocity = velocity;
    navigator?.pop();
  }

  @override
  Widget buildModalBarrier() {
    return buildFamilyBarrier(
      route: this,
      barrierColor: barrierColor,
      dismissible: barrierDismissible,
      semanticsLabel: barrierLabel,
      curve: barrierCurve,
      onDismiss: _dismissFromBarrier,
    );
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final Widget content = DisplayFeatureSubScreen(
      anchorPoint: anchorPoint,
      child: _AdaptiveChrome<T>(route: this),
    );
    return capturedThemes?.wrap(content) ?? content;
  }
}

/// One sheet of the stack, with its pages, how far it has come in, and where
/// its anchored edge sits when floating.
class _SheetEntry {
  _SheetEntry({required this.page, this.controller});

  final Widget page;

  /// Null for the first sheet, which moves with the route.
  final AnimationController? controller;

  final GlobalKey stackKey = GlobalKey(debugLabel: 'FamilyPageStack');
  final Completer<Object?> result = Completer<Object?>();
  final _AnchorMemory anchorMemory = _AnchorMemory();

  final _SheetCollapse collapse = _SheetCollapse();

  /// The sheet's height from the last layout it wasn't collapsed in, to shrink
  /// it evenly from. Null until it has been laid out.
  double? naturalHeight;

  bool isLeaving = false;

  bool get isFirst => controller == null;
}

class _RouteStackHost implements FamilyStackHost {
  _RouteStackHost(this.route);

  final FamilyModalRoute<dynamic> route;

  @override
  Future<Object?> pushStacked(Widget page) => route._pushSheet(page);

  @override
  void closeSheetOf(FamilyPageStackState stack, Object? result) {
    for (final sheet in route._sheets) {
      if (sheet.stackKey.currentState == stack) {
        route._closeSheet(sheet, result);
        return;
      }
    }
  }
}

/// A sheet ready to show, with its surface around the page stack and how far
/// it has come in.
class _SheetView {
  const _SheetView({
    required this.entry,
    required this.progress,
    required this.child,
  });

  final _SheetEntry entry;

  /// 0 to 1, how far this sheet has come in on its own. Always 1 for the
  /// first sheet. The route's own animation moves the whole stack instead.
  final double progress;

  final Widget child;
}

/// Shows every sheet in the presentation the route resolves to. Docked and
/// floating share this one wrapper, so a switch between them only moves the
/// sheets.
class _AdaptiveChrome<T> extends StatefulWidget {
  const _AdaptiveChrome({required this.route});

  final FamilyModalRoute<T> route;

  @override
  State<_AdaptiveChrome<T>> createState() => _AdaptiveChromeState<T>();
}

class _AdaptiveChromeState<T> extends State<_AdaptiveChrome<T>> {
  FamilyModalRoute<T> get _route => widget.route;

  /// Back closes the active sheet once it has no page left to pop.
  void _handleBack(bool didPop) {
    if (didPop || _route.sheetCount <= 1 || !_route.canUserDismiss) return;
    final active = _route._activeSheet;
    final stack = active.stackKey.currentState as FamilyPageStackState?;
    if (stack?.canPopPage ?? false) return;
    _route._closeSheet(active, null);
  }

  @override
  Widget build(BuildContext context) {
    final style = _route._resolve(context);
    _route._current = style;

    final alignment = switch (style.placement) {
      FamilyDockedPlacement() => Alignment.topCenter,
      FamilyFloatingPlacement(:final anchor) => switch (anchor) {
          FamilyAnchor.top => Alignment.topCenter,
          FamilyAnchor.center => Alignment.center,
          FamilyAnchor.bottom => Alignment.bottomCenter,
        },
    };

    return FamilyStackHostScope(
      host: _route._host,
      child: FamilyPresentationScope(
        presentation: switch (style.placement) {
          FamilyDockedPlacement() => FamilyPresentation.docked,
          FamilyFloatingPlacement() => FamilyPresentation.floating,
        },
        // Sheets come and go, so what to listen to is rebuilt with them.
        child: ValueListenableBuilder<int>(
          valueListenable: _route._sheetsChanged,
          builder: (context, _, __) => ListenableBuilder(
            listenable: Listenable.merge([
              _route.animation!,
              for (final sheet in _route._sheets)
                if (sheet.controller case final controller?) controller,
            ]),
            builder: (context, _) {
              final active = _route._activeSheet;
              final views = [
                for (final sheet in _route._sheets)
                  _SheetView(
                    entry: sheet,
                    progress: sheet.controller?.value ?? 1,
                    child: Builder(
                      builder: (context) =>
                          (_route.surfaceBuilder ?? defaultFamilySurface)(
                        context,
                        _CollapsibleStack(
                          collapse: sheet.collapse,
                          child: FamilyPageStack(
                            key: sheet.stackKey,
                            initialPage: sheet.page,
                            transitionBuilder: _route.pageTransitionBuilder,
                            motion: _route.pageMotion,
                            canUserPop: () => _route.canUserDismiss,
                            handlesBack: sheet == active,
                            alignment: alignment,
                          ),
                        ),
                      ),
                    ),
                  ),
              ];

              return PopScope(
                canPop: _route.sheetCount <= 1,
                onPopInvokedWithResult: (didPop, _) => _handleBack(didPop),
                child: _SheetChrome<T>(
                  route: _route,
                  style: style,
                  routeProgress: _route.animation!.value,
                  sheets: views,
                  frontIndex: _route._sheets.indexOf(active),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/widgets.dart';

/// How sheets pushed with [FamilyPushStyle.stacked] look behind the one in
/// front.
@immutable
class FamilyStackStyle {
  const FamilyStackStyle({
    this.maxVisibleBehind = 2,
    this.peek = 16,
    this.scaleStep = 0.05,
    this.dimStep = 0.06,
    this.dimColor = const Color(0xFF000000),
  })  : assert(maxVisibleBehind >= 0),
        assert(scaleStep >= 0 && scaleStep < 1),
        assert(dimStep >= 0 && dimStep <= 1);

  /// How many sheets stay visible behind the front one. Older ones fade out.
  final int maxVisibleBehind;

  /// How far, in pixels, each sheet behind peeks above the one in front.
  final double peek;

  /// How much smaller each level behind gets, as a fraction of its size.
  final double scaleStep;

  /// How much darker each level behind gets, as an opacity of [dimColor].
  final double dimStep;

  final Color dimColor;

  @override
  bool operator ==(Object other) =>
      other is FamilyStackStyle &&
      other.maxVisibleBehind == maxVisibleBehind &&
      other.peek == peek &&
      other.scaleStep == scaleStep &&
      other.dimStep == dimStep &&
      other.dimColor == dimColor;

  @override
  int get hashCode =>
      Object.hash(maxVisibleBehind, peek, scaleStep, dimStep, dimColor);
}

/// What tapping outside closes when sheets are stacked.
enum FamilyBarrierDismiss {
  /// Only the sheet in front.
  top,

  /// Every sheet at once.
  all,
}

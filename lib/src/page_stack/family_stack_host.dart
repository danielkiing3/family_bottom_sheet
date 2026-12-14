import 'package:flutter/widgets.dart';

import 'family_page_stack.dart';

/// How [FamilyPageStackState.pushPage] shows the new page.
enum FamilyPushStyle {
  /// Inside the current sheet, which resizes to the new page.
  frame,

  /// As a new sheet on top of the current one, which stays visible behind it.
  stacked,
}

/// What hosts a [FamilyPageStack] and can put whole sheets on top of it.
/// [FamilyModalRoute] is one; a stack without a host can only push into its
/// frame.
abstract interface class FamilyStackHost {
  /// Shows [page] as the first page of a new sheet on top. Completes with the
  /// value that sheet is closed with.
  Future<Object?> pushStacked(Widget page);

  /// Closes the sheet that [stack] belongs to with [result].
  void closeSheetOf(FamilyPageStackState stack, Object? result);
}

/// Makes a [FamilyStackHost] available to the page stacks below it.
class FamilyStackHostScope extends InheritedWidget {
  const FamilyStackHostScope({
    super.key,
    required this.host,
    required super.child,
  });

  final FamilyStackHost host;

  static FamilyStackHost? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<FamilyStackHostScope>()?.host;

  @override
  bool updateShouldNotify(FamilyStackHostScope oldWidget) =>
      host != oldWidget.host;
}

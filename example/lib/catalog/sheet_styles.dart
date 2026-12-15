import 'package:family_bottom_sheet/family_bottom_sheet.dart';
import 'package:family_bottom_sheet_example/theme/theme.dart';
import 'package:flutter/material.dart';

/// The fully rounded Family style surface.
Widget familySurface(BuildContext context, Widget child) {
  final surface = Material(
    color: context.colors.surface,
    borderRadius: BorderRadius.circular(36),
    clipBehavior: Clip.antiAlias,
    child: child,
  );

  if (FamilyPresentation.maybeOf(context) != FamilyPresentation.docked) {
    return surface;
  }
  return SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: surface,
    ),
  );
}

FamilyPresentationStyle floatingInLandscape(BuildContext context) =>
    MediaQuery.orientationOf(context) == Orientation.landscape
        ? const FamilyPresentationStyle.sheet(
            placement: FamilySheetPlacement.floating(),
          )
        : const FamilyPresentationStyle.sheet();

Widget scaleTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  return FadeTransition(
    opacity: animation,
    child: ScaleTransition(
      scale: Tween<double>(begin: 0.9, end: 1).animate(animation),
      child: FadeTransition(
        opacity: ReverseAnimation(secondaryAnimation),
        child: child,
      ),
    ),
  );
}

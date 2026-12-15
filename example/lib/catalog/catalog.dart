import 'package:family_bottom_sheet/material.dart';
import 'package:family_bottom_sheet_example/catalog/sheet_styles.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/choose_emoji/choose_emoji_content.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/helps_support/help_support_content.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/options/options_content.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/stacked/sheet_sizes_content.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/stacked/stack_lists_content.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/stacked/stacked_content.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/use_cases/locked_content.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/use_cases/long_list_content.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/use_cases/pick_result_content.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/use_cases/processing_content.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/use_cases/state_kept_content.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/use_cases/transfer_flow_content.dart';
import 'package:family_bottom_sheet_example/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

typedef Demo = ({
  String title,
  IconData icon,
  Future<void> Function(BuildContext context) open,
});

typedef DemoSection = ({String title, List<Demo> demos});

final List<DemoSection> demoSections = [
  (title: 'Flows', demos: _flows),
  (title: 'Stacked sheets', demos: _stacked),
  (title: 'Stacked sheet sizes', demos: _stackedSizes),
  (title: 'Scrolling', demos: _scrolling),
  (title: 'Presentation', demos: _presentation),
  (title: 'Look', demos: _look),
];

final List<Demo> _flows = [
  (
    title: 'Options',
    icon: IconsaxPlusLinear.menu,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          builder: (_) => const OptionsContent(),
        ),
  ),
  (
    title: 'Pages keep their state',
    icon: IconsaxPlusLinear.save_2,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          builder: (_) => const StateKeptContent(),
        ),
  ),
  (
    title: 'Return a result (page to page, then to this screen)',
    icon: IconsaxPlusLinear.colorfilter,
    open: (context) async {
      final colour = await FamilyModalSheet.show<String>(
        context: context,
        builder: (_) => const PickResultContent(),
      );
      if (!context.mounted) return;
      showResult(
        context,
        colour == null ? 'Closed without a colour' : 'You picked $colour',
      );
    },
  ),
  (
    title: 'Replace a page, then start over',
    icon: IconsaxPlusLinear.send_2,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          builder: (_) => const TransferFlowContent(),
        ),
  ),
];

final List<Demo> _stacked = [
  (
    title: 'Push a page or put a sheet on top',
    icon: IconsaxPlusLinear.layer,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          builder: (_) => const StackedContent(),
        ),
  ),
  (
    title: 'Tapping outside closes every sheet',
    icon: IconsaxPlusLinear.layer,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          barrierDismiss: FamilyBarrierDismiss.all,
          builder: (_) => const StackedContent(),
        ),
  ),
  (
    title: 'Three sheets visible behind',
    icon: IconsaxPlusLinear.layer,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          stackStyle: const FamilyStackStyle(maxVisibleBehind: 3, peek: 12),
          builder: (_) => const StackedContent(),
        ),
  ),
  (
    title: 'Floating stack',
    icon: IconsaxPlusLinear.layer,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: _floating,
          builder: (_) => const StackedContent(),
        ),
  ),
  (
    title: 'List behind keeps its scroll position',
    icon: IconsaxPlusLinear.task_square,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          builder: (_) => const ScrolledListContent(),
        ),
  ),
  (
    title: 'Deep stack of long lists',
    icon: IconsaxPlusLinear.chart_2,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          builder: (_) => const DeepStackContent(),
        ),
  ),
  (
    title: 'Deep stack of long lists, floating',
    icon: IconsaxPlusLinear.chart_2,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: _floating,
          builder: (_) => const DeepStackContent(),
        ),
  ),
];

final List<Demo> _stackedSizes = [
  (
    title: 'Different sizes, floating',
    icon: IconsaxPlusLinear.maximize_4,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: _floating,
          builder: (_) => const SheetSizesContent(),
        ),
  ),
  (
    title: 'Different sizes, docked',
    icon: IconsaxPlusLinear.maximize_4,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: const FamilyPresentationStyle.sheet(),
          builder: (_) => const SheetSizesContent(),
        ),
  ),
  (
    title: 'Start with a short sheet',
    icon: IconsaxPlusLinear.maximize_4,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: _floating,
          builder: (_) => const SheetSizesContent(size: SheetSize.short),
        ),
  ),
  (
    title: 'Sheet behind grows while covered',
    icon: IconsaxPlusLinear.maximize_4,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: _floating,
          builder: (_) => const GrowWhileCoveredContent(),
        ),
  ),
  (
    title: 'IntrinsicHeight surface',
    icon: IconsaxPlusLinear.maximize_4,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: _floating,
          surfaceBuilder: (context, child) =>
              IntrinsicHeight(child: familySurface(context, child)),
          builder: (_) => const SheetSizesContent(),
        ),
  ),
  (
    title: 'Material surface',
    icon: IconsaxPlusLinear.maximize_4,
    open: (context) => FamilyMaterialSheet.show<void>(
          context: context,
          backgroundColor: context.colors.surface,
          showDragHandle: true,
          builder: (_) => const SheetSizesContent(),
        ),
  ),
];

final List<Demo> _scrolling = [
  (
    title: 'Long list (pull down from the top to close)',
    icon: IconsaxPlusLinear.task_square,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: const FamilyPresentationStyle.sheet(
            maxHeightFactor: 0.8,
          ),
          builder: (_) => const LongListContent(),
        ),
  ),
  (
    title: 'Long list (scrolling never closes)',
    icon: IconsaxPlusLinear.task_square,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: const FamilyPresentationStyle.sheet(
            maxHeightFactor: 0.8,
            dragFromScroll: false,
          ),
          builder: (_) => const LongListContent(),
        ),
  ),
  (
    title: 'Choose Emoji (search field, capped height)',
    icon: IconsaxPlusLinear.emoji_happy,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          surfaceBuilder: (context, child) => familySurface(
            context,
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 415),
              child: child,
            ),
          ),
          builder: (_) => const ChooseEmojiContent(),
        ),
  ),
];

final List<Demo> _presentation = [
  (
    title: 'Adaptive (floating sheet on tablets)',
    icon: IconsaxPlusLinear.monitor_mobbile,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: const FamilyPresentationStyle.adaptive(),
          builder: (_) => const TransferFlowContent(),
        ),
  ),
  (
    title: 'Floating sheet, always',
    icon: IconsaxPlusLinear.maximize_4,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: _floating,
          builder: (_) => const TransferFlowContent(),
        ),
  ),
  (
    title: 'Floating sheet, centre anchor and wider',
    icon: IconsaxPlusLinear.maximize_4,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: const FamilyPresentationStyle.sheet(
            placement: FamilySheetPlacement.floating(
              anchor: FamilyAnchor.center,
              maxWidth: 640,
            ),
          ),
          builder: (_) => const TransferFlowContent(),
        ),
  ),
  (
    title: 'Your own rule, floating in landscape and docked in portrait',
    icon: IconsaxPlusLinear.rotate_right,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: const FamilyPresentationStyle.resolve(
            floatingInLandscape,
          ),
          builder: (_) => const TransferFlowContent(),
        ),
  ),
  (
    title: "The theme's presentation without drag to close",
    icon: IconsaxPlusLinear.lock,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: FamilySheetTheme.of(context)
              .presentation
              .copyWith(enableDrag: false),
          builder: (_) => const LockedContent(),
        ),
  ),
  (
    title: 'Block closing while a payment processes',
    icon: IconsaxPlusLinear.card,
    open: (context) => Navigator.of(context).push(
          ProcessingSheetRoute<void>(
            surfaceBuilder: familySurface,
            builder: (_) => const ProcessingContent(),
          ),
        ),
  ),
  (
    title: "Locked (tap outside or drag won't close)",
    icon: IconsaxPlusLinear.lock_1,
    open: (context) async {
      final accepted = await FamilyModalSheet.show<bool>(
        context: context,
        isDismissible: false,
        presentation: const FamilyPresentationStyle.sheet(enableDrag: false),
        builder: (_) => const LockedContent(),
      );
      if (!context.mounted) return;
      showResult(context, accepted == true ? 'Accepted' : 'Declined');
    },
  ),
];

final List<Demo> _look = [
  (
    title: 'Material preset (Helps & Support)',
    icon: IconsaxPlusLinear.support,
    open: (context) => FamilyMaterialSheet.show<void>(
          context: context,
          backgroundColor: context.colors.surface,
          showDragHandle: true,
          builder: (_) => const HelpSupportContent(),
        ),
  ),
  (
    title: 'Material preset as a card (padding and corners)',
    icon: IconsaxPlusLinear.support,
    open: (context) => FamilyMaterialSheet.show<void>(
          context: context,
          backgroundColor: context.colors.surface,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          borderRadius: BorderRadius.circular(36),
          builder: (_) => const HelpSupportContent(),
        ),
  ),
  (
    title: 'Bouncy springs (sheet and pages)',
    icon: IconsaxPlusLinear.flash_1,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: const FamilyPresentationStyle.sheet(
            motion: FamilyMotion.spring(
              duration: Duration(milliseconds: 500),
              bounce: 0.25,
            ),
          ),
          pageMotion: const FamilyMotion.spring(
            duration: Duration(milliseconds: 450),
            bounce: 0.3,
          ),
          builder: (_) => const TransferFlowContent(),
        ),
  ),
  (
    title: 'Curved motion instead of springs',
    icon: IconsaxPlusLinear.chart_1,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          presentation: const FamilyPresentationStyle.sheet(
            motion: FamilyMotion.curved(Duration(milliseconds: 250)),
          ),
          pageMotion: const FamilyMotion.curved(Duration(milliseconds: 200)),
          builder: (_) => const TransferFlowContent(),
        ),
  ),
  (
    title: 'Fade through page transition',
    icon: IconsaxPlusLinear.arrange_square,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          pageTransitionBuilder: FamilyPageTransitions.fadeThrough(),
          builder: (_) => const TransferFlowContent(),
        ),
  ),
  (
    title: 'Custom page transition (scale)',
    icon: IconsaxPlusLinear.maximize_3,
    open: (context) => FamilyModalSheet.show<void>(
          context: context,
          pageMotion: const FamilyMotion.curved(
            Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          ),
          pageTransitionBuilder: scaleTransition,
          builder: (_) => const TransferFlowContent(),
        ),
  ),
];

const _floating = FamilyPresentationStyle.sheet(
  placement: FamilySheetPlacement.floating(),
);

void showResult(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

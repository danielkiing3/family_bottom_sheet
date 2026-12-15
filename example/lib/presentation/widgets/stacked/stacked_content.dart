import 'package:family_bottom_sheet/family_bottom_sheet.dart';
import 'package:family_bottom_sheet_example/common/button/custom_button.dart';
import 'package:family_bottom_sheet_example/common/text/hint_text.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/family_bottom_sheet_shell.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

class StackedContent extends StatefulWidget {
  const StackedContent({super.key, this.sheet = 1, this.page = 1});

  final int sheet;
  final int page;

  @override
  State<StackedContent> createState() => _StackedContentState();
}

class _StackedContentState extends State<StackedContent> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    final stack = FamilyModalSheet.of(context);

    return FamilyBottomSheetShell(
      headerText: widget.page == 1
          ? 'Sheet ${widget.sheet}'
          : 'Sheet ${widget.sheet}, page ${widget.page}',
      children: [
        const HintText(
          'Push a page to change this sheet, or put a new sheet on top and '
          'watch this one peek out behind it.',
        ),
        SizedBox(height: 16 + 12.0 * (widget.page - 1)),
        CustomTestButton(
          text: 'Tapped $_taps times',
          icon: IconsaxPlusLinear.add_circle,
          onTap: () => setState(() => _taps++),
        ),
        CustomTestButton(
          text: 'Push a page',
          icon: IconsaxPlusLinear.arrow_right_3,
          onTap: () => stack.pushPage<void>(
            StackedContent(sheet: widget.sheet, page: widget.page + 1),
          ),
        ),
        CustomTestButton(
          text: 'Put a sheet on top',
          icon: IconsaxPlusLinear.layer,
          onTap: () => stack.pushPage<void>(
            StackedContent(sheet: widget.sheet + 1),
            style: FamilyPushStyle.stacked,
          ),
        ),
      ],
    );
  }
}

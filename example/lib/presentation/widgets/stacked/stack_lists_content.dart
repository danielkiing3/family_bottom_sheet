import 'package:family_bottom_sheet/family_bottom_sheet.dart';
import 'package:family_bottom_sheet_example/common/button/button.dart';
import 'package:family_bottom_sheet_example/common/list_row/list_row.dart';
import 'package:family_bottom_sheet_example/common/text/hint_text.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/family_bottom_sheet_shell.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

class ScrolledListContent extends StatelessWidget {
  const ScrolledListContent({super.key});

  @override
  Widget build(BuildContext context) {
    return FamilyBottomSheetShell(
      headerText: '100 rows',
      children: [
        const HintText(
          'Scroll down, then put a short sheet on top. Close it and the list '
          'is where you left it.',
        ),
        const SizedBox(height: 10),
        CustomTestButton(
          text: 'Put a short sheet on top',
          icon: IconsaxPlusLinear.layer,
          onTap: () => FamilyModalSheet.of(context).pushPage<void>(
            const _OnTopContent(),
            style: FamilyPushStyle.stacked,
          ),
        ),
        const SizedBox(height: 10),
        const _Rows(count: 100),
      ],
    );
  }
}

class DeepStackContent extends StatefulWidget {
  const DeepStackContent({super.key, this.sheet = 1});

  final int sheet;

  @override
  State<DeepStackContent> createState() => _DeepStackContentState();
}

class _DeepStackContentState extends State<DeepStackContent> {
  bool _pushing = false;

  Future<void> _push(int count) async {
    final stack = FamilyModalSheet.of(context);
    setState(() => _pushing = true);
    for (var i = 1; i <= count; i++) {
      if (!mounted) return;
      stack.pushPage<void>(
        DeepStackContent(sheet: widget.sheet + i),
        style: FamilyPushStyle.stacked,
      );
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }
    if (mounted) setState(() => _pushing = false);
  }

  @override
  Widget build(BuildContext context) {
    return FamilyBottomSheetShell(
      headerText: 'Sheet ${widget.sheet}',
      children: [
        const HintText(
          'Turn on the performance overlay on the home screen, then push '
          'sheets and watch the frame times.',
        ),
        const SizedBox(height: 10),
        PillButtons(
          buttons: [
            (label: 'Push 1', onTap: _pushing ? null : () => _push(1)),
            (label: 'Push 10', onTap: _pushing ? null : () => _push(10)),
            (label: 'Close all', onTap: () => Navigator.of(context).pop()),
          ],
        ),
        const SizedBox(height: 10),
        const _Rows(count: 500),
      ],
    );
  }
}

class _OnTopContent extends StatelessWidget {
  const _OnTopContent();

  @override
  Widget build(BuildContext context) {
    return FamilyBottomSheetShell(
      headerText: 'On top',
      children: [
        const HintText('Close this and the list behind is where you left it.'),
        const SizedBox(height: 16),
        CustomTestButton(
          text: 'Close',
          icon: IconsaxPlusLinear.close_circle,
          onTap: () => FamilyModalSheet.of(context).popPage(),
        ),
      ],
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: ListView.builder(
        padding: EdgeInsets.zero,
        itemCount: count,
        itemBuilder: (context, index) => ListRow(
          icon: IconsaxPlusLinear.document_text,
          title: 'Row ${index + 1}',
        ),
      ),
    );
  }
}

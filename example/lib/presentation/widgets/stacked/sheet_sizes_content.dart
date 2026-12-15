import 'package:family_bottom_sheet/family_bottom_sheet.dart';
import 'package:family_bottom_sheet_example/common/button/button.dart';
import 'package:family_bottom_sheet_example/common/list_row/list_row.dart';
import 'package:family_bottom_sheet_example/common/text/hint_text.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/family_bottom_sheet_shell.dart';
import 'package:family_bottom_sheet_example/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

enum SheetSize {
  short(rows: 0),
  medium(rows: 3),
  tall(rows: 6),
  typing(rows: 0),
  loading(rows: 6);

  const SheetSize({required this.rows});

  final int rows;

  String get label => '${name[0].toUpperCase()}${name.substring(1)}';
}

/// A sheet of the chosen size, with buttons to put another size on top or to
/// resize this one. Typing brings up the keyboard, and loading grows once its
/// rows arrive.
class SheetSizesContent extends StatefulWidget {
  const SheetSizesContent({
    super.key,
    this.sheet = 1,
    this.size = SheetSize.tall,
  });

  final int sheet;
  final SheetSize size;

  @override
  State<SheetSizesContent> createState() => _SheetSizesContentState();
}

class _SheetSizesContentState extends State<SheetSizesContent> {
  bool _showDetails = false;
  late bool _loading = widget.size == SheetSize.loading;

  @override
  void initState() {
    super.initState();
    if (_loading) {
      Future<void>.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) setState(() => _loading = false);
      });
    }
  }

  void _putOnTop(SheetSize size) {
    FamilyModalSheet.of(context).pushPage<void>(
      SheetSizesContent(sheet: widget.sheet + 1, size: size),
      style: FamilyPushStyle.stacked,
    );
  }

  void _resize(SheetSize size) {
    FamilyModalSheet.of(context).pushPage<void>(
      SheetSizesContent(sheet: widget.sheet, size: size),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FamilyBottomSheetShell(
      headerText: 'Sheet ${widget.sheet}, ${widget.size.name}',
      children: [
        if (widget.size == SheetSize.typing) ...[
          const _TypingField(),
          const SizedBox(height: 12),
        ],
        if (_loading)
          const _Loading()
        else if (widget.size.rows > 0)
          Flexible(
            child: SingleChildScrollView(
              child: Column(children: _rows(widget.size.rows, 'Row')),
            ),
          ),
        CustomTestButton(
          text: _showDetails ? 'Hide details' : 'Show details',
          icon: _showDetails
              ? IconsaxPlusLinear.arrow_up_2
              : IconsaxPlusLinear.arrow_down_1,
          onTap: () => setState(() => _showDetails = !_showDetails),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _showDetails
              ? Column(children: _rows(4, 'Detail'))
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 12),
        const HintText('Put a sheet on top'),
        _sizeButtons(
          const [SheetSize.short, SheetSize.medium, SheetSize.tall],
          _putOnTop,
        ),
        _sizeButtons(const [SheetSize.typing, SheetSize.loading], _putOnTop),
        const SizedBox(height: 12),
        const HintText('Resize this sheet'),
        _sizeButtons(
          const [SheetSize.short, SheetSize.medium, SheetSize.tall],
          _resize,
        ),
      ],
    );
  }
}

/// Covers itself with a short sheet, then grows while it's behind, to show it
/// stays tucked in.
class GrowWhileCoveredContent extends StatefulWidget {
  const GrowWhileCoveredContent({super.key});

  @override
  State<GrowWhileCoveredContent> createState() =>
      _GrowWhileCoveredContentState();
}

class _GrowWhileCoveredContentState extends State<GrowWhileCoveredContent> {
  int _rowCount = 1;

  void _coverThenGrow() {
    setState(() => _rowCount = 1);
    FamilyModalSheet.of(context).pushPage<void>(
      const SheetSizesContent(sheet: 2, size: SheetSize.short),
      style: FamilyPushStyle.stacked,
    );
    Future<void>.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _rowCount = 8);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FamilyBottomSheetShell(
      headerText: 'Sheet 1, $_rowCount rows',
      children: [
        ..._rows(_rowCount, 'Row'),
        const SizedBox(height: 12),
        CustomTestButton(
          text: 'Cover me, then grow',
          icon: IconsaxPlusLinear.layer,
          onTap: _coverThenGrow,
        ),
      ],
    );
  }
}

List<Widget> _rows(int count, String label) => [
      for (var i = 1; i <= count; i++)
        ListRow(icon: IconsaxPlusLinear.document_text, title: '$label $i'),
    ];

Widget _sizeButtons(List<SheetSize> sizes, ValueChanged<SheetSize> onPick) {
  return PillButtons(
    buttons: [
      for (final size in sizes) (label: size.label, onTap: () => onPick(size)),
    ],
  );
}

class _TypingField extends StatelessWidget {
  const _TypingField();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return TextField(
      decoration: InputDecoration(
        hintText: 'Type to bring up the keyboard',
        filled: true,
        fillColor: colors.surfaceSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: context.colors.iconHighlighted,
          ),
        ),
      ),
    );
  }
}

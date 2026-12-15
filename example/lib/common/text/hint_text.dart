import 'package:family_bottom_sheet_example/theme/theme.dart';
import 'package:flutter/material.dart';

class HintText extends StatelessWidget {
  const HintText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: context.textStyles.bodySmall.copyWith(
        color: context.colors.textWeak,
      ),
    );
  }
}

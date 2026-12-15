import 'package:family_bottom_sheet_example/common/button/custom_button.dart';
import 'package:flutter/material.dart';

class PillButtons extends StatelessWidget {
  const PillButtons({super.key, required this.buttons});

  final List<({String label, VoidCallback? onTap})> buttons;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          for (final (index, button) in buttons.indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(
              child: CustomTestButton(
                text: button.label,
                isCircular: true,
                padding: EdgeInsets.zero,
                onTap: button.onTap,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

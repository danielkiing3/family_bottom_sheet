import 'package:family_bottom_sheet_example/theme/theme.dart';
import 'package:flutter/material.dart';

class ListRow extends StatelessWidget {
  const ListRow({super.key, required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const SizedBox(width: 2),
          Icon(icon, color: colors.iconDefault),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.bodyLarge.copyWith(
                color: colors.textDefault,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

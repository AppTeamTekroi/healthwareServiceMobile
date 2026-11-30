import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:multi_dropdown/multi_dropdown.dart';

import 'color/appColor.dart';

/// Fault-category row. The package's default ListTile sits inside a colored
/// box, which Flutter rejects because the ink splash would be hidden.
Widget faultMenuItem(DropdownItem<String> item, int index, VoidCallback onTap) {
  final selected = item.selected;
  return Material(
    color: selected
        ? AppColors.primary.withValues(alpha: 0.08)
        : Colors.white,
    child: InkWell(
      onTap: item.disabled ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_box : Icons.check_box_outline_blank,
              size: 18,
              color: selected ? AppColors.primary : Colors.grey,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                item.label,
                style: GoogleFonts.roboto(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: AppColors.hwSlate900,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

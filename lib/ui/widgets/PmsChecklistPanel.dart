import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/appColor.dart';

/// Read-only PMS checklist (template preview or live call items).
class PmsChecklistPanel extends StatelessWidget {
  final String? templateName;
  final bool loading;
  final List<Map<String, dynamic>> items;
  final bool showCompletion;
  final String emptyText;

  const PmsChecklistPanel({
    super.key,
    this.templateName,
    this.loading = false,
    required this.items,
    this.showCompletion = false,
    this.emptyText = 'No PMS checklist for this equipment',
  });

  static bool _flag(dynamic v) => v == 1 || v == true || v == '1';

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Loading checklist…',
          style: GoogleFonts.inter(fontSize: 13, color: AppColors.hwSlate),
        ),
      );
    }
    if (items.isEmpty) {
      return Text(
        emptyText,
        style: GoogleFonts.inter(fontSize: 13, color: AppColors.hwSlate),
      );
    }

    final total = items.length;
    final done = items.where((it) => _flag(it['is_completed'])).length;
    final pending = items
        .where((it) => _flag(it['is_required']) && !_flag(it['is_completed']))
        .length;
    final name = (templateName ?? '').trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (name.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              name,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.hwSlate900,
              ),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: Text(
                showCompletion
                    ? '$done / $total completed'
                    : '$total item${total == 1 ? '' : 's'}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.hwSlate900,
                ),
              ),
            ),
            if (showCompletion && pending > 0)
              Text(
                '$pending required pending',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.red.shade700,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (final item in items) _itemRow(item),
      ],
    );
  }

  Widget _itemRow(Map<String, dynamic> item) {
    final title = '${item['title'] ?? ''}'.trim();
    final required = _flag(item['is_required']);
    final completed = showCompletion && _flag(item['is_completed']);
    final value = '${item['value'] ?? ''}'.trim();
    final remark = '${item['remark'] ?? ''}'.trim();
    final meta = [
      if (value.isNotEmpty) value,
      if (remark.isNotEmpty) remark,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            completed
                ? Icons.check_circle
                : Icons.radio_button_unchecked,
            size: 18,
            color: completed
                ? Colors.green
                : (required ? Colors.red.shade300 : AppColors.hwSlate200),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  required ? '$title *' : title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.hwSlate900,
                  ),
                ),
                if (meta.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      meta,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.hwSlate,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

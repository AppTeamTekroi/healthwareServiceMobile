import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/appColor.dart';
import 'ServiceTicketCard.dart';

/// Shared hero header for service detail screens (matches list ticket cards).
class ServiceDetailHeader extends StatelessWidget {
  final String equipment;
  final String serviceCode;
  final int status;
  final String typeLabel;
  final bool isReopen;
  final String? metaLine;
  final Widget? trailing;

  const ServiceDetailHeader({
    super.key,
    required this.equipment,
    required this.serviceCode,
    required this.status,
    required this.typeLabel,
    this.isReopen = false,
    this.metaLine,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hwSlate200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: AppColors.primary),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            equipment.isEmpty ? '--' : equipment,
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.hwSlate900,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            serviceCode.isEmpty ? '--' : serviceCode,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.hwSlate,
                            ),
                          ),
                          if (metaLine != null && metaLine!.trim().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              metaLine!,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppColors.hwSlate400,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        StatusPill(status: status),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isReopen
                                ? AppColors.pillAmberBg
                                : AppColors.pillBlueBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            typeLabel,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isReopen
                                  ? AppColors.pillAmberFg
                                  : AppColors.pillBlueFg,
                            ),
                          ),
                        ),
                        if (trailing != null) ...[
                          const SizedBox(height: 8),
                          trailing!,
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact section label used above detail cards.
class ServiceDetailSectionLabel extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const ServiceDetailSectionLabel({
    super.key,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.hwSlate900,
                letterSpacing: 0.3,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

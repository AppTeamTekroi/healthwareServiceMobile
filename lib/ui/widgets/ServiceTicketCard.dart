import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../color/appColor.dart';
import '../commonStatus.dart';
import 'service_reopen_parent.dart';

class StatusPill extends StatelessWidget {
  final int status;
  const StatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final label = getStatusText(status, "Assigned");
    final palette = _palette(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: palette.$1,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: palette.$2,
        ),
      ),
    );
  }

  static (Color, Color) _palette(int status) {
    switch (status) {
      case 9:
      case 10:
        return (AppColors.pillGreenBg, AppColors.pillGreenFg);
      case 11:
        return (AppColors.pillAmberBg, AppColors.pillAmberFg);
      case 5:
      case 2:
      case 7:
        return (AppColors.pillBlueBg, AppColors.pillBlueFg);
      case 3:
      case 6:
      case 8:
      case 12:
        return (AppColors.pillRedBg, AppColors.pillRedFg);
      default:
        return (AppColors.pillAmberBg, AppColors.pillAmberFg);
    }
  }
}

class ServiceTicketCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback? onViewDetails;
  final VoidCallback? onViewParent;
  final VoidCallback? onMilestone;
  final VoidCallback? onEngineers;
  final VoidCallback? onAction;
  final String actionLabel;
  final String footerText;
  final Widget? bottomBar;

  const ServiceTicketCard({
    super.key,
    required this.data,
    this.onViewDetails,
    this.onViewParent,
    this.onMilestone,
    this.onEngineers,
    this.onAction,
    this.actionLabel = 'SERVICE',
    this.footerText = '',
    this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    final status = displayServiceStatus(data);
    final equipment = (data['equipment_name'] ?? '--').toString();
    final serviceCode = (data['service_no_prefix'] ?? '--').toString();
    final serviceDate = (data['service_date'] ?? '--').toString();
    final requestedBy = (data['request_by'] ?? '--').toString();
    final contact = (data['request_mobile'] ?? '--').toString();
    final issue = (data['remarks'] ?? '').toString();
    final isReopen = ServiceReopenParent.isReopen(data);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        // border: Border.all(color: AppColors.hwSlate100),
        border: Border(
          left: BorderSide(
            color: AppColors.primary,
            width: 4,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Expanded(
                    //   child: Column(
                    //     crossAxisAlignment: CrossAxisAlignment.start,
                    //     children: [
                    //       Text(
                    //         equipment,
                    //         style: GoogleFonts.inter(
                    //           fontSize: 18,
                    //           fontWeight: FontWeight.w700,
                    //           color: AppColors.hwSlate900,
                    //         ),
                    //       ),
                    //       const SizedBox(height: 4),
                    //       StatusPill(status: status),
                    //     ],
                    //   ),
                    // ),
                    Text(
                      equipment,
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.hwSlate900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    StatusPill(status: status),

                    Spacer(),
                    if (onViewParent != null) ...[
                      _CardIconButton(
                        icon: Icons.call_split_outlined,
                        tooltip: 'View Parent Service',
                        color: AppColors.pillAmberFg,
                        onTap: onViewParent!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onViewDetails != null)
                      _CardIconButton(
                        icon: Icons.remove_red_eye_outlined,
                        tooltip: 'View Details',
                        color: AppColors.hwBlue,
                        onTap: onViewDetails!,
                      ),
                    if (onMilestone != null) ...[
                      const SizedBox(width: 6),
                      _CardIconButton(
                        icon: Icons.timeline,
                        tooltip: 'Milestone',
                        color: AppColors.primary,
                        onTap: onMilestone!,
                      ),
                    ],
                    if (onEngineers != null) ...[
                      const SizedBox(width: 6),
                      _CardIconButton(
                        icon: Icons.engineering_outlined,
                        tooltip: 'Assign engineers',
                        color: AppColors.pillGreenFg,
                        onTap: onEngineers!,
                      ),
                    ],
                    if (onAction != null) ...[
                      const SizedBox(width: 6),
                      _CardIconButton(
                        icon: Icons.build_circle_outlined,
                        tooltip: actionLabel,
                        color: AppColors.pillAmberFg,
                        onTap: onAction!,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                if (isReopen)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.pillAmberBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        ServiceReopenParent.parentCode(data).isEmpty
                            ? 'Reopen call'
                            : 'Reopen from ${ServiceReopenParent.parentCode(data)}',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.pillAmberFg,
                        ),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: _Field(
                          label: 'Service Code',
                          value: serviceCode,
                          alignEnd: false),
                    ),
                    Expanded(
                      child: _Field(
                          label: 'Service Date',
                          value: serviceDate,
                          alignEnd: true),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _Field(
                          label: 'Requested By',
                          value: requestedBy,
                          alignEnd: false),
                    ),
                    Expanded(
                      child: _CallField(value: contact),
                    ),
                  ],
                ),
                // if (issue.trim().isNotEmpty) ...[
                //   // const SizedBox(height: 14),
                //   // const Divider(height: 1, color: AppColors.hwSlate100),
                //   const SizedBox(height: 8),
                //
                //       Text(
                //         maxLines: 4,
                //             overflow: TextOverflow.ellipsis,
                //         'ISSUE DESCRIPTION : $issue',
                //         style: GoogleFonts.inter(
                //           fontSize: 11,
                //           fontWeight: FontWeight.w700,
                //           color: AppColors.hwSlate400,
                //           letterSpacing: 0.3,
                //         ),
                //       ),
                //       // const SizedBox(width: 4),
                //       // Expanded(
                //       //   child: Text(
                //       //     maxLines: 4,
                //       //     overflow: TextOverflow.ellipsis,
                //       //     issue,
                //       //     style: GoogleFonts.inter(
                //       //       fontSize: 13,
                //       //       color: AppColors.hwSlate,
                //       //       height: 1.4,
                //       //       fontStyle:
                //       //       status == 9 ? FontStyle.italic : FontStyle.normal,
                //       //     ),
                //       //   ),
                //       // ),
                //
                //   const SizedBox(height: 4),
                //
                //   Row(
                //     children: [
                //       Expanded(
                //         child: Text(
                //           "Created: $footerText",
                //           style: GoogleFonts.inter(
                //             fontSize: 11,
                //             color: AppColors.black,
                //           ),
                //         ),
                //       ),
                //       const SizedBox(width: 6),
                //       _ServiceTypeChip(
                //         label: getServiceText(
                //             (data['service_type'] is int)
                //                 ? data['service_type'] as int
                //                 : int.tryParse('${data['service_type']}') ?? 0),
                //       ),
                //     ],
                //   ),
                //
                // ],
              ],
            ),
          ),
          if (bottomBar != null) bottomBar!,
          // Container(
          //   color: AppColors.primary,
          //   padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          //   child: Row(
          //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
          //     children: [
          //       Expanded(
          //         child: Text(
          //           "Created: $footerText",
          //           style: GoogleFonts.inter(
          //             fontSize: 11,
          //             color: AppColors.white,
          //           ),
          //         ),
          //       ),
          //       const SizedBox(width: 6),
          //       _ServiceTypeChip(
          //         label: getServiceText(
          //             (data['service_type'] is int)
          //                 ? data['service_type'] as int
          //                 : int.tryParse('${data['service_type']}') ?? 0),
          //       ),
          //       if (onAction != null)
          //         GestureDetector(
          //           onTap: onAction,
          //           child: Container(
          //             padding: const EdgeInsets.symmetric(
          //                 horizontal: 16, vertical: 2),
          //             decoration: BoxDecoration(
          //               color: AppColors.primary,
          //               borderRadius: BorderRadius.circular(8),
          //             ),
          //             child: Text(
          //               actionLabel,
          //               style: GoogleFonts.inter(
          //                 fontSize: 11,
          //                 fontWeight: FontWeight.w700,
          //                 color: Colors.white,
          //                 letterSpacing: 0.4,
          //               ),
          //             ),
          //           ),
          //         ),
          //     ],
          //   ),
          // ),
        ],
      ),
    );
  }
}

class _ServiceTypeChip extends StatelessWidget {
  final String label;
  const _ServiceTypeChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        // color: AppColors.pillBlueBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
          fontStyle: FontStyle.italic,

        ),
      ),
    );
  }
}

class _CallField extends StatelessWidget {
  final String value;
  const _CallField({required this.value});

  Future<void> _dial() async {
    final digits = value.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: digits);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canCall = value.replaceAll(RegExp(r'[^0-9+]'), '').isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'CONTACT',
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.hwSlate400,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 2),
        GestureDetector(
          onTap: canCall ? _dial : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: canCall ? AppColors.hwBlue : AppColors.hwSlate900,
                  decoration:
                      canCall ? TextDecoration.underline : TextDecoration.none,
                ),
              ),
              if (canCall) ...[
                const SizedBox(width: 6),
                Icon(Icons.call, size: 14, color: AppColors.pillGreenFg),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CardIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;
  const _CardIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String value;
  final bool alignEnd;
  const _Field(
      {required this.label, required this.value, required this.alignEnd});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.hwSlate400,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.hwSlate900,
          ),
        ),
      ],
    );
  }
}

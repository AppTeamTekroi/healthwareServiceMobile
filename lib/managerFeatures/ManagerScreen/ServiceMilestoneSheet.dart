import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../ui/color/appColor.dart';
import '../../ui/hw_safe.dart';
import '../ManagerController/managerService_controller.dart';

class ServiceMilestoneSheet extends StatelessWidget {
  /// Optional override — pass any Rx list of milestone entries. When null,
  /// falls back to [ManagerServiceController.action] (manager flow).
  final RxList<dynamic>? actions;
  const ServiceMilestoneSheet({super.key, this.actions});

  String _formatDateTime(String? timestamp) {
    if (timestamp == null || timestamp.isEmpty) return '--';
    try {
      return DateFormat('dd MMM yyyy hh:mm a').format(DateTime.parse(timestamp));
    } catch (_) {
      return '--';
    }
  }

  @override
  Widget build(BuildContext context) {
    final RxList<dynamic> source = actions ??
        Get.find<ManagerServiceController>().action;
    final media = MediaQuery.of(context);

    return Container(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.75),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(22),
        ),
      ),
      child: HwSafeBottom(
        extra: 8,
        child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                height: 3,
                width: 80,
                decoration: BoxDecoration(
                  color: AppColors.hwSlate200,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Milestones',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.hwSlate900,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: Obx(() {
                if (source.isEmpty) {
                  return Center(
                    child: Text(
                      'No milestones available',
                      style: GoogleFonts.inter(
                          color: AppColors.hwSlate, fontSize: 13),
                    ),
                  );
                }
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: source.length,
                  itemBuilder: (context, index) {
                    final item = source[index];
                    final isLast = index == source.length - 1;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 88,
                          child: Text(
                            _formatDateTime(item['created_at']),
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppColors.hwSlate,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary,
                                border: Border.all(
                                  color: AppColors.pillRedBg,
                                  width: 3,
                                ),
                              ),
                            ),
                            if (!isLast)
                              Container(
                                width: 2,
                                height: 48,
                                color: AppColors.hwSlate200,
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.hwBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.hwSlate100),
                            ),
                            child: Text(
                              '${item['action'] ?? '--'}',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.hwSlate900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

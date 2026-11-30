import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'CommonBackground.dart';
import 'color/appColor.dart';

/// Full-screen milestone timeline rendered over [CommonBackground].
///
/// Caller passes its own controller-backed [actions] list and [loading]
/// flag, plus an [onLoad] hook the screen calls in initState to fetch the
/// data for the given service.
class MilestoneScreen extends StatefulWidget {
  final String serviceCode;
  final RxList<dynamic> actions;
  final RxBool loading;
  final Future<void> Function() onLoad;

  const MilestoneScreen({
    super.key,
    required this.serviceCode,
    required this.actions,
    required this.loading,
    required this.onLoad,
  });

  @override
  State<MilestoneScreen> createState() => _MilestoneScreenState();
}

class _MilestoneScreenState extends State<MilestoneScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onLoad();
    });
  }

  String _formatDateTime(String? timestamp) {
    if (timestamp == null || timestamp.isEmpty) return '--';
    try {
      return DateFormat('dd MMM yyyy hh:mm a')
          .format(DateTime.parse(timestamp));
    } catch (_) {
      return '--';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.hwBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.hwSlate900,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.hwSlate200),
        ),
        title: Text(
          'Milestones — ${widget.serviceCode}',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => widget.onLoad(),
          ),
        ],
      ),
      body: CommonBackground(withImage: false,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Obx(() {
              if (widget.loading.value && widget.actions.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }
              if (widget.actions.isEmpty) {
                return Center(
                  child: Text(
                    'No milestones available',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.hwSlate,
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: widget.onLoad,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 24, top: 4),
                  itemCount: widget.actions.length,
                  itemBuilder: (context, index) {
                    final item = widget.actions[index];
                    final isLast = index == widget.actions.length - 1;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 92,
                          child: Text(
                            _formatDateTime(item['created_at']),
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppColors.hwSlate900,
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
                                height: 56,
                                color: AppColors.hwSlate200,
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: AppColors.hwSlate100),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0A000000),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item['action'] ?? '--'}',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.hwSlate900,
                                  ),
                                ),
                                if ('${item['by'] ?? item['user_name'] ?? ''}'
                                    .isNotEmpty)
                                  Padding(
                                    padding:
                                        const EdgeInsets.only(top: 4),
                                    child: Text(
                                      'By ${item['by'] ?? item['user_name']}',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        color: AppColors.hwSlate,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

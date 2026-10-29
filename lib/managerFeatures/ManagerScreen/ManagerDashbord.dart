import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../ManagerController/managerService_controller.dart';
import '../ManagerWidget/PmConvertSheet.dart';
import '../ManagerWidget/PmScheduleSheet.dart';
import '../ManagerWidget/RaiseServiceSheet.dart';
import 'PmsListScreen.dart';

const _kBg = Color(0xFFF6F7F9);
const _kOnSurface = Color(0xFF111827);
const _kSubtle = Color(0xFF6B7280);
const _kCardBorder = Color(0xFFE5E7EB);

// Status-tile palette
const _kAmber = Color(0xFFF59E0B);
const _kBlue = Color(0xFF3B82F6);
const _kIndigo = Color(0xFF6366F1);
const _kGreen = Color(0xFF10B981);
const _kSlate = Color(0xFF64748B);
const _kViolet = Color(0xFF8B5CF6);
const _kCyan = Color(0xFF06B6D4);



class ManagerDashboard extends StatefulWidget {
  const ManagerDashboard({super.key});

  @override
  State<ManagerDashboard> createState() => _ManagerDashboardState();
}

class _ManagerDashboardState extends State<ManagerDashboard> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // controller.fetchOverview(context);
      // controller.fetchUpcomingPms(context, withinDays: 30);
    });
  }

  Future<void> _refresh() async {
    await Future.wait([
      controller.fetchOverview(context),
      controller.fetchUpcomingPms(context, withinDays: 30),
    ]);
  }

  /// Reads a count from `controller.overview` tolerantly:
  /// tries the exact key, lowercase, snake-case, and camelCase variants so
  /// the dashboard doesn't silently show 0 because the backend used a
  /// slightly different casing.
  int _val(String key) {
    final overview = controller.overview;
    final candidates = <String>{
      key,
      key.toLowerCase(),
      key.replaceAll(' ', '_').toLowerCase(),
      // snake_case → camelCase
      key.replaceAllMapped(
          RegExp(r'_([a-z])'), (m) => m[1]!.toUpperCase()),
    };
    dynamic v;
    for (final k in candidates) {
      if (overview.containsKey(k)) {
        v = overview[k];
        break;
      }
    }
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? 0}') ?? 0;
  }

  void _openRaiseServiceSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const RaiseServiceSheet(),
    );
  }

  void _openPmScheduleSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PmScheduleSheet(),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning ! 🌞';
    if (h < 17) return 'Good Afternoon 🌞';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Greeting
                Text(
                  _greeting(),
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: _kSubtle,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                // const SizedBox(height: 4),
                // Obx(() {
                //   final isLoading = controller.isLoadingOverview.value;
                //   return Row(
                //     children: [
                //       Container(
                //         width: 8,
                //         height: 8,
                //         decoration: BoxDecoration(
                //           color: isLoading
                //               ? const Color(0xFFF59E0B)
                //               : const Color(0xFF10B981),
                //           shape: BoxShape.circle,
                //         ),
                //       ),
                //       const SizedBox(width: 6),
                //       Text(
                //         isLoading ? 'Syncing…' : 'Live',
                //         style: GoogleFonts.inter(
                //           fontSize: 12,
                //           color: _kSubtle,
                //           fontWeight: FontWeight.w600,
                //         ),
                //       ),
                //     ],
                //   );
                // }),

                // const SizedBox(height: 18),

                // Highlight row: Working / Completed (the two most-important KPIs)
                // Obx(() => Row(
                //       children: [
                //         Expanded(
                //           child: _hero(
                //             label: 'Working',
                //             count: _val('working'),
                //             color: AppColors.primary,
                //             icon: Icons.sync,
                //           ),
                //         ),
                //         const SizedBox(width: 12),
                //         Expanded(
                //           child: _hero(
                //             label: 'Completed',
                //             count: _val('completed'),
                //             color: const Color(0xFF10B981),
                //             icon: Icons.check_circle_outline,
                //           ),
                //         ),
                //       ],
                //     )),

                const SizedBox(height: 12),

                // Secondary KPIs grid — bound to overview API
                Obx(() => GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      mainAxisExtent: 78,
                      children: [
                        _kpi('Pending', _val('pending'),
                            icon: Icons.hourglass_empty,
                            color: _kAmber),
                        // _kpi('Working', _val('working'),
                        //     icon: Icons.sync,
                        //     color: AppColors.primary),
                        _kpi('En Route', _val('enroute'),
                            icon: Icons.directions_car_outlined,
                            color: AppColors.primary),
                        _kpi('On Site', _val('working'),
                            icon: Icons.location_on_outlined,
                            color: _kCyan),
                        _kpi('Spare', _val('spare'),
                            icon: Icons.inventory_2_outlined,
                            color: _kViolet),
                        // _kpi('Dispatch', _val('dispatch'),
                        //     icon: Icons.local_shipping_outlined,
                        //     color: _kIndigo),
                        _kpi('On Hold', _val('hold'),
                            icon: Icons.pause_circle_outline,
                            color: _kSlate),
                        // _kpi('Completed', _val('completed'),
                        //     icon: Icons.check_circle_outline,
                        //     color: _kGreen),
                        _kpi('Rejected', _val('rejected'),
                            icon: Icons.cancel_outlined,
                            color: AppColors.primary),
                      ],
                    )),
                //
                // const SizedBox(height: 18),
                //
                // // CTA
                // _ctaButton(),

                const SizedBox(height: 24),

                // Timeline section
                _sectionHeader(
                    'Maintenance Timeline', 'Upcoming PMs (next 30 days)'),
                const SizedBox(height: 14),
                _pmsList(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── tiles ───────────────────────────────────────────────────────────

  Widget _hero({
    required String label,
    required int count,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const Spacer(),
              Text(
                '$count',
                style: GoogleFonts.inter(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: color,
                  height: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label.toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: _kSubtle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpi(String label, int count,
      {required IconData icon, Color? color}) {
    final tint = color ?? _kSubtle;
    final isEmpty = count == 0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(13, 10, 10, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              // border: Border.all(color: _kCardBorder),

              border: Border(
            left: BorderSide(
            color: tint,
              width: 3,
            ),
    ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [

                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(icon, size: 14, color: tint),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _kSubtle,
                        ),
                      ),
                    ),
                  ],
                ),

                Text(
                  '$count',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isEmpty ? _kSubtle : tint,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          // Positioned(
          //   left: 0,
          //   top: 0,
          //   bottom: 0,
          //   child: Container(width: 3, color: tint),
          // ),
        ],
      ),
    );
  }


  Widget _ctaButton() {
    return GestureDetector(
      onTap: _openRaiseServiceSheet,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              'New Service Request',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, String subtitle) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _kOnSurface,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: _kSubtle,
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: () => Get.to(() => const PmsListScreen()),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 6),
                child: Text(
                  'View All',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _kSubtle,
                  ),
                ),
              ),
            ),
           
          ],
        ),
      ],
    );
  }

  Widget _pmsList() {
    return Obx(() {
      final loading = controller.isLoadingPms.value;
      final list = controller.pmsUpcomingList;
      if (loading && list.isEmpty) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(
              child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2))),
        );
      }
      if (list.isEmpty) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: _kCardBorder),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            'No upcoming PMs in the next 30 days.',
            style: GoogleFonts.inter(fontSize: 13, color: _kSubtle),
          ),
        );
      }
      return Column(
        children: [
          for (int i = 0; i < list.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _pmItem(Map<String, dynamic>.from(list[i] as Map)),
          ]
        ],
      );
    });
  }

  Widget _pmItem(Map<String, dynamic> pm) {
    final equipment =
        '${pm['equipment_name'] ?? pm['equipment'] ?? '—'}';
    final dept = '${pm['last_service_date'] ?? pm['last_service_date'] ?? '—'}';
    final dateStr = '${pm['next_service_date'] ?? pm['due_date'] ?? ''}';
    final status = _pmStatus(pm);

    final isOverdue = status == 'overdue';
    final isToday = status == 'today';
    final isCompleted = status == 'completed';
    final iconColor = isOverdue
        ? AppColors.primary
        : isCompleted
            ? const Color(0xFF10B981)
            : isToday
                ? const Color(0xFFF59E0B)
                : const Color(0xFF6366F1);
    final icon = isCompleted
        ? Icons.verified_outlined
        : isOverdue
            ? Icons.error_outline
            : isToday
                ? Icons.event
                : Icons.build;
    final badge = isOverdue
        ? 'OVERDUE'
        : isCompleted
            ? 'COMPLETED'
            : isToday
                ? 'TODAY'
                : 'UPCOMING';
    final badgeColor = isOverdue
        ? AppColors.primary
        : isCompleted
            ? const Color(0xFF10B981)
            : isToday
                ? const Color(0xFFF59E0B)
                : const Color(0xFF6366F1);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openPmAsService(pm),
      child: _timelineItem(
        icon: icon,
        iconColor: iconColor,
        title: equipment,
        badge: badge,
        badgeColor: badgeColor,
        schedule: _scheduleLabel(dateStr),
        dept: dateStr,
        last: dept
      ),
    );
  }

  void _openPmAsService(Map<String, dynamic> pm) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: PmConvertSheet(pm: pm),
      ),
    );
  }

  // ignore: unused_element
  void _legacyOpenPmAsService(Map<String, dynamic> pm) {
    int? asInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse('${v ?? ''}');
    }

    final equipmentId =
        asInt(pm['equipment_id'] ?? pm['equipmentId'] ?? pm['id']);
    final customerId =
        asInt(pm['customer_id'] ?? pm['customerId']);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: RaiseServiceSheet(
          prefillCustomerId: customerId,
          prefillEquipmentId: equipmentId,
          prefillType: '2', // PMS
        ),
      ),
    );
  }

  /// Computes status purely from `next_service_date` vs today.
  /// Returns: 'overdue' | 'today' | 'upcoming' | 'completed'.
  String _pmStatus(Map<String, dynamic> pm) {
    final raw = '${pm['status'] ?? ''}'.toLowerCase();
    if (raw == 'completed') return 'completed';
    final next = DateTime.tryParse('${pm['next_service_date'] ?? ''}');
    if (next == null) return 'upcoming';
    final today = DateTime.now();
    final daysRemaining = DateTime(next.year, next.month, next.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (daysRemaining < 0) return 'overdue';
    if (daysRemaining == 0) return 'today';
    return 'upcoming';
  }

  String _scheduleLabel(String dateStr) {
    final d = DateTime.tryParse(dateStr);
    if (d == null) return dateStr.isEmpty ? '—' : dateStr;
    final today = DateTime.now();
    final delta = DateTime(d.year, d.month, d.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (delta == 0) return 'Today';
    if (delta == 1) return 'Tomorrow';
    if (delta == -1) return 'Yesterday';
    if (delta > 0) return 'In $delta days';
    return '${-delta} days overdue';
  }

  Widget _timelineItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String badge,
    required Color badgeColor,
    required String schedule,
    required String dept,
    required String last,

  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kCardBorder),
      ),
      child: Row(
        children: [
          // Container(
          //   width: 44,
          //   height: 44,
          //   decoration: BoxDecoration(
          //     color: iconColor.withOpacity(0.08),
          //     borderRadius: BorderRadius.circular(12),
          //   ),
          //   child: Icon(icon, color: iconColor, size: 20),
          // ),
          // const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _kOnSurface,
                        ),
                      ),
                    ),
                    // Icon(Icons.schedule, size: 12, color: _kSubtle),
                    // const SizedBox(width: 4),
                    Text(schedule,
                        style: GoogleFonts.inter(
                            fontSize: 11, color: _kSubtle)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: badgeColor.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge,
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: badgeColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [

                    // Container(
                    //   width: 3,
                    //   height: 3,
                    //   margin: const EdgeInsets.symmetric(horizontal: 6),
                    //   decoration: BoxDecoration(
                    //     color: _kCardBorder,
                    //     shape: BoxShape.circle,
                    //   ),
                    // ),
                    Text("Last: $dept",
                        style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _kOnSurface)),
                    Text("Next: $dept",
                        style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _kOnSurface)),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: _kSubtle, size: 20),
        ],
      ),
    );
  }
}

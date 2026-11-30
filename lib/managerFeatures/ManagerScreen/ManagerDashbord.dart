import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../ManagerController/managerService_controller.dart';
import 'AerbListScreen.dart';
import 'EnquiryListScreen.dart';
import 'PmsListScreen.dart';

const _kBg = Color(0xFFF6F7F9);
const _kOnSurface = Color(0xFF111827);
const _kSubtle = Color(0xFF6B7280);
const _kCardBorder = Color(0xFFE5E7EB);

// Status-tile palette
const _kAmber = Color(0xFFF59E0B);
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

  Future<void> _refresh() async {
    await controller.fetchOverview(context);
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

                const SizedBox(height: 12),

                // Secondary KPIs grid — bound to overview API
                Obx(() {
                  final _ = controller.overview.length;
                  return GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 78,
                  children: [
                    _kpi('Pending', _val('pending'),
                        icon: Icons.hourglass_empty,
                        color: _kAmber,
                        onTap: () => controller.openServiceStatus(0)),
                    _kpi('En Route', _val('enroute'),
                        icon: Icons.directions_car_outlined,
                        color: AppColors.primary,
                        onTap: () => controller.openServiceStatus(4)),
                    _kpi('On Site', _val('working'),
                        icon: Icons.location_on_outlined,
                        color: _kCyan,
                        onTap: () => controller.openServiceStatus(5)),
                    _kpi('Spare', _val('spare'),
                        icon: Icons.inventory_2_outlined,
                        color: _kViolet,
                        onTap: () => controller.openPendingSpares()),
                    _kpi('On Hold', _val('hold'),
                        icon: Icons.pause_circle_outline,
                        color: _kSlate,
                        onTap: () => controller.openServiceStatus(11)),
                    _kpi('Rejected', _val('rejected'),
                        icon: Icons.cancel_outlined,
                        color: AppColors.primary,
                        onTap: () => controller.openRejectedForReassign()),
                  ],
                );
                }),

                const SizedBox(height: 24),

                _navButton(
                  title: 'PMS',
                  subtitle: 'This month pending to assign',
                  icon: Icons.event_available_outlined,
                  onTap: () => Get.to(() => const PmsListScreen()),
                ),
                const SizedBox(height: 10),
                _navButton(
                  title: 'AERB expiry',
                  subtitle: 'Licences due within one month',
                  icon: Icons.verified_user_outlined,
                  onTap: () => Get.to(() => const AerbListScreen()),
                ),
                const SizedBox(height: 10),
                _navButton(
                  title: 'Check enquiry',
                  subtitle: 'Raised enquiries to handle',
                  icon: Icons.forum_outlined,
                  onTap: () => Get.to(() => const EnquiryListScreen()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── tiles ───────────────────────────────────────────────────────────

  Widget _kpi(String label, int count,
      {required IconData icon, Color? color, VoidCallback? onTap}) {
    final tint = color ?? _kSubtle;
    final isEmpty = count == 0;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(13, 10, 10, 10),
                decoration: BoxDecoration(
                  color: Colors.white,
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
            ],
          ),
        ),
      ),
    );
  }


  Widget _navButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kCardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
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
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _kSubtle,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: _kSubtle, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

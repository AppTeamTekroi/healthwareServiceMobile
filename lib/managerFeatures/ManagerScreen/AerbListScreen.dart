import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../ManagerController/managerService_controller.dart';

const _kBg = Color(0xFFF6F7F9);
const _kOnSurface = Color(0xFF111827);
const _kSubtle = Color(0xFF6B7280);
const _kCardBorder = Color(0xFFE5E7EB);

class AerbListScreen extends StatefulWidget {
  const AerbListScreen({super.key});

  @override
  State<AerbListScreen> createState() => _AerbListScreenState();
}

class _AerbListScreenState extends State<AerbListScreen> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      controller.fetchUpcomingAerb(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              size: 18, color: _kOnSurface),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'AERB expiry',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: _kOnSurface,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _kCardBorder),
        ),
      ),
      body: Obx(() {
        final loading = controller.isLoadingAerb.value;
        final list = controller.aerbUpcomingList;
        if (loading && list.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (list.isEmpty) {
          return Center(
            child: Text(
              'No AERB licences expiring within one month.',
              style: GoogleFonts.inter(fontSize: 14, color: _kSubtle),
            ),
          );
        }
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => controller.fetchUpcomingAerb(context),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final item = Map<String, dynamic>.from(list[i] as Map);
              return _AerbCard(item: item);
            },
          ),
        );
      }),
    );
  }
}

class _AerbCard extends StatelessWidget {
  final Map<String, dynamic> item;
  const _AerbCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final name = '${item['equipment_name'] ?? item['equipment'] ?? '—'}';
    final serial = '${item['serial_no'] ?? '—'}';
    final expiry = '${item['expiry_date'] ?? item['AERB_licenses_expiry'] ?? '—'}';
    final zone = '${item['zone'] ?? item['Region'] ?? '—'}';
    final days = item['days_remaining'] is int
        ? item['days_remaining'] as int
        : int.tryParse('${item['days_remaining'] ?? ''}') ?? 0;
    final isToday = days == 0;
    final badge = isToday ? 'TODAY' : 'UPCOMING';
    final badgeColor =
        isToday ? const Color(0xFFF59E0B) : AppColors.primary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _kOnSurface,
                  ),
                ),
              ),
              Text(
                isToday ? 'Expires today' : 'In $days days',
                style: GoogleFonts.inter(fontSize: 11, color: _kSubtle),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
          const SizedBox(height: 8),
          Text(
            'S/N $serial  ·  Zone $zone',
            style: GoogleFonts.inter(fontSize: 12, color: _kSubtle),
          ),
          const SizedBox(height: 4),
          Text(
            'AERB expiry: $expiry',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

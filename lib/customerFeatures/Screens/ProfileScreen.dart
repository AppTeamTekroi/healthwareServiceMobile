import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/controller/global_controller.dart';
import 'package:get/get.dart';

import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../equipmentWidget/profileWidget.dart';

class Profile extends StatefulWidget {
  const Profile({super.key});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  final GlobalController gc = Get.find<GlobalController>();

  String _v(dynamic x) {
    if (x == null) return '--';
    final s = '$x'.trim();
    return s.isEmpty || s == 'null' ? '--' : s;
  }

  Future<void> _openEdit() async {
    final data = Map<String, dynamic>.from(gc.profile);
    await showModalBottomSheet<void>(
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: ProfileWidget(
          name: _v(data['name']),
          email: _v(data['email']),
          mobile: _v(data['mobile']),
        ),
      ),
    );
    if (mounted) {
      await gc.profileList(showLoader: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => gc.profileList(showLoader: false),
        child: Obx(() {
          if (gc.isLoading2.value && gc.profile.isEmpty) {
            return CommonStyles.shimmerWidget();
          }
          if (gc.errorMessage2.isNotEmpty && gc.profile.isEmpty) {
            return CommonStyles.listingEmpty(gc.errorMessage2.value);
          }

          final p = gc.profile;
          final name = _v(p['name']);
          final hasManager = _v(p['zone_manager_name']) != '--';

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(name),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Account',
                  rows: [
                    ('Name', name),
                    ('Role', _v(p['job_title'])),
                    ('BP Code', _v(p['party_code'])),
                    ('Phone', _v(p['mobile'])),
                    ('Email', _v(p['email'])),
                    ('Address', _v(p['location'])),
                    ('Region', _v(p['region'])),
                  ],
                ),
                if (hasManager) ...[
                  const SizedBox(height: 12),
                  _sectionCard(
                    title: 'Your manager',
                    rows: [
                      ('Name', _v(p['zone_manager_name'])),
                      ('Phone', _v(p['zone_manager_mobile'])),
                      ('Email', _v(p['zone_manager_email'])),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                _sectionCard(
                  title: 'Healthware',
                  rows: const [
                    (
                      'Address',
                      '4th Floor, Serene Towers, Road No. 10, Banjara Hills, Hyderabad 500034'
                    ),
                    ('Phone', '+91 40-2331-8224'),
                    ('Email', 'info@healthwareindia.com'),
                    ('Website', 'www.healthwareindia.com'),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _header(String name) {
    return Row(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: Colors.white,
          child: ClipOval(
            child: Image.asset(
              AppImagePaths.kims,
              fit: BoxFit.cover,
              width: 52,
              height: 52,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name == '--' ? 'Profile' : name,
                style: GoogleFonts.roboto(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                'Hello, welcome back to your account.',
                style: GoogleFonts.roboto(
                  fontSize: 13,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: _openEdit,
          child: Container(
            width: 42,
            height: 42,
            decoration: CommonStyles.listingPanel(border: Colors.white70),
            child: const Icon(Icons.edit_outlined, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required List<(String, String)> rows,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: CommonStyles.listingPanel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.roboto(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          ...rows.map((row) => _detailRow(row.$1, row.$2)),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: GoogleFonts.roboto(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Colors.white70,
              ),
            ),
          ),
          Text(
            ':',
            style: GoogleFonts.roboto(fontSize: 12, color: Colors.white54),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.roboto(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

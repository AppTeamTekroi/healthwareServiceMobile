import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Login/loginScreen.dart';
import '../Login/login_controller.dart';
import '../core/logindetail.dart';
import 'Buttons/button.dart';
import 'color/appColor.dart';
import 'hw_safe.dart';

/// Profile bottom sheet: user details + logout (manager / engineer shells).
class ProfileBottomSheet extends StatefulWidget {
  const ProfileBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const ProfileBottomSheet(),
    );
  }

  @override
  State<ProfileBottomSheet> createState() => _ProfileBottomSheetState();
}

class _ProfileBottomSheetState extends State<ProfileBottomSheet> {
  String _name = '—';
  String _roleLabel = '—';
  String _userId = '—';
  bool _loading = true;
  bool _loggingOut = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = await LoginHelper.getUser();
    final prefs = await SharedPreferences.getInstance();
    final role = user['role'] is int
        ? user['role'] as int
        : int.tryParse('${user['role'] ?? ''}');
    final mobile = prefs.getString('mobile') ?? '';
    if (!mounted) return;
    setState(() {
      _name = (user['name'] as String?)?.trim().isNotEmpty == true
          ? user['name'] as String
          : 'User';
      _userId = '${user['id'] ?? '—'}';
      _roleLabel = _roleName(role);
      if (mobile.isNotEmpty) {
        // shown below if present
      }
      _loading = false;
      _mobile = mobile;
    });
  }

  String _mobile = '';

  String _roleName(int? role) {
    switch (role) {
      case 1:
        return 'Customer';
      case 2:
        return 'Engineer (FSE)';
      case 3:
        return 'Manager (RSM)';
      case 4:
        return 'NSM';
      default:
        return role != null ? 'Role $role' : '—';
    }
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    try {
      final lc = Get.isRegistered<LoginController>()
          ? Get.find<LoginController>()
          : Get.put(LoginController());
      final response = await lc.logOutUser();
      if (response == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', '');
        await prefs.setInt('userId', 0);
        await prefs.setString('name', '');
        await prefs.setInt('loginType', 0);
        if (mounted) Navigator.of(context).pop();
        Get.offAll(() => const LoginScreen());
      } else {
        Get.snackbar('Unable to LogOut', 'Try again!');
      }
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: HwSafeBottom(
        extra: 8,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              const SizedBox(height: 14),
              Text(
                'Profile',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.hwSlate900,
                ),
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else ...[
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.primary.withOpacity(0.12),
                  child: Text(
                    _name.isNotEmpty ? _name[0].toUpperCase() : '?',
                    style: GoogleFonts.inter(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _name,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hwSlate900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _roleLabel,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.hwSlate,
                  ),
                ),
                const SizedBox(height: 16),
                _infoRow('User ID', _userId),
                if (_mobile.isNotEmpty) _infoRow('Mobile', _mobile),
                const SizedBox(height: 20),
                ButtonBS(
                  title: _loggingOut ? 'Logging out...' : 'Logout',
                  textColor: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  width: w * 0.85,
                  height: h * 0.055,
                  padding: 5.0,
                  backgroundColor: AppColors.primary,
                  borderRadius: 25,
                  prefixIcon: Icons.logout,
                  prefixIconColor: Colors.white,
                  separatePrefixIcon: 6,
                  onPressed: _loggingOut ? null : _logout,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.hwSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.hwSlate900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

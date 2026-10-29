import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../ManagerController/managerService_controller.dart';

class EngineerAssignSheet extends StatefulWidget {
  final Map<String, dynamic> service;
  const EngineerAssignSheet({super.key, required this.service});

  @override
  State<EngineerAssignSheet> createState() => _EngineerAssignSheetState();
}

class _EngineerAssignSheetState extends State<EngineerAssignSheet> {
  final ManagerServiceController controller =
      Get.find<ManagerServiceController>();
  final Set<int> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.engineerList(context);
    });
  }

  List<dynamic> get _alreadyAssigned =>
      (widget.service['engineers'] as List?) ?? const [];

  Map<String, dynamic>? _assignedEntry(int id) {
    for (final e in _alreadyAssigned) {
      if (e is Map && e['id'] == id) return Map<String, dynamic>.from(e);
    }
    return null;
  }

  (String, Color)? _assignedStatus(int? status) {
    switch (status) {
      case 2:
        return ('Approved', AppColors.pillGreenFg);
      case 3:
        return ('Rejected', AppColors.pillRedFg);
      case null:
        return null;
      default:
        return ('Pending', AppColors.pillAmberFg);
    }
  }

  Future<void> _confirmAndAssign(List<Map<String, dynamic>> engineers) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Assign Engineers',
          style: GoogleFonts.inter(
              fontSize: 15, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Do you want to assign the following engineers?',
              style: GoogleFonts.inter(fontSize: 13),
            ),
            const SizedBox(height: 8),
            ...engineers.map((e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('• ${e['name'] ?? '--'}',
                      style: GoogleFonts.inter(fontSize: 13)),
                )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel',
                style: GoogleFonts.inter(color: AppColors.hwSlate)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Confirm',
                style: GoogleFonts.inter(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final body = {
      'service_id': widget.service['id'],
      'engineerId': engineers.map((e) => e['id']).toList(),
      'action': 'Engineers Assigned',
    };

    try {
      LoadingOverlay.show('Updating assignment');
      final response = await controller.assignEngineer(context, body);
      LoadingOverlay.hide();
      if (!mounted) return;
      Navigator.of(context).pop(true);
      CommonStyles.showSnackbar(
        status: response['success'] == true,
        message: response['message']?.toString() ?? 'Engineers assigned.',
      );
      controller.serviceList(context, null);
    } catch (_) {
      LoadingOverlay.hide();
      CommonStyles.showSnackbar(
          status: false, message: 'Something went wrong');
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Container(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.78),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(22),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
            const SizedBox(height: 12),
            Text(
              'Assign Engineers',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.hwSlate900,
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: Obx(() {
                if (controller.isLoading1.value) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final engineers = controller.engineer;
                if (engineers.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'No engineers available',
                      style: GoogleFonts.inter(
                          color: AppColors.hwSlate, fontSize: 13),
                    ),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  itemCount: engineers.length,
                  separatorBuilder: (_, __) => const Divider(
                      height: 1, color: AppColors.hwSlate100),
                  itemBuilder: (context, index) {
                    final e =
                        Map<String, dynamic>.from(engineers[index] as Map);
                    final id = e['id'] is int
                        ? e['id'] as int
                        : int.tryParse('${e['id']}') ?? -1;
                    final assigned = _assignedEntry(id);
                    final status = _assignedStatus(assigned?['status']);
                    final disabled = assigned != null;
                    final selected = _selectedIds.contains(id);

                    return CheckboxListTile(
                      value: selected,
                      activeColor: AppColors.primary,
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 4),
                      onChanged: disabled
                          ? null
                          : (v) => setState(() {
                                if (v == true) {
                                  _selectedIds.add(id);
                                } else {
                                  _selectedIds.remove(id);
                                }
                              }),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${e['name'] ?? '--'}',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.hwSlate900,
                              ),
                            ),
                          ),
                          if (status != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: status.$2.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                status.$1,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: status.$2,
                                ),
                              ),
                            ),
                        ],
                      ),
                      subtitle: e['mobile'] != null
                          ? Text(
                              '${e['mobile']}',
                              style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppColors.hwSlate),
                            )
                          : null,
                    );
                  },
                );
              }),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Obx(() {
                final loading = controller.isLoading2.value;
                final canAssign = _selectedIds.isNotEmpty && !loading;
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canAssign
                        ? AppColors.primary
                        : AppColors.hwSlate200,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: canAssign
                      ? () {
                          final picked = controller.engineer
                              .where((e) => _selectedIds.contains(
                                  e['id'] is int
                                      ? e['id']
                                      : int.tryParse('${e['id']}') ?? -1))
                              .map((e) => Map<String, dynamic>.from(e as Map))
                              .toList();
                          _confirmAndAssign(picked);
                        }
                      : null,
                  child: Text(
                    loading
                        ? 'Assigning...'
                        : 'Assign Selected (${_selectedIds.length})',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

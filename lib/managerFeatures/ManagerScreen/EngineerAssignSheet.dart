import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../../ui/hw_safe.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../ManagerController/managerService_controller.dart';
import '../ManagerWidget/EngineerPickerPanel.dart';

class EngineerAssignSheet extends StatefulWidget {
  final Map<String, dynamic> service;
  /// When set (e.g. rejected engineer), that engineer is pre-selected for reassign.
  final int? preselectEngineerId;

  const EngineerAssignSheet({
    super.key,
    required this.service,
    this.preselectEngineerId,
  });

  @override
  State<EngineerAssignSheet> createState() => _EngineerAssignSheetState();
}

class _EngineerAssignSheetState extends State<EngineerAssignSheet> {
  final ManagerServiceController controller =
      Get.find<ManagerServiceController>();
  final Set<int> _selectedIds = {};
  final List<int> _selectionOrder = [];
  int? _primaryId;
  String? _locationStatus;

  @override
  void initState() {
    super.initState();
    _primaryId = _existingPrimaryId();
    final pre = widget.preselectEngineerId;
    if (pre != null) {
      _selectedIds.add(pre);
      _selectionOrder.add(pre);
      _primaryId ??= pre;
    }
    final existing = '${widget.service['location_status'] ?? ''}'.trim().toLowerCase();
    if (existing == 'local' || existing == 'outstation') {
      _locationStatus = existing;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.engineerList(context);
    });
  }

  List<dynamic> get _alreadyAssigned =>
      (widget.service['engineers'] as List?) ?? const [];

  int? _existingPrimaryId() {
    final stored = _asInt(widget.service['primary_engineer_id']);
    if (stored != null && stored > 0) return stored;
    for (final e in _alreadyAssigned) {
      if (e is! Map) continue;
      if (_asInt(e['is_primary']) == 1) return _asInt(e['id']);
    }
    for (final e in _alreadyAssigned) {
      if (e is! Map) continue;
      if (_asInt(e['status']) == 3) continue;
      return _asInt(e['id']);
    }
    return null;
  }

  /// Already on the call (except rejected) plus engineers selected now.
  List<int> get _primaryChoiceIds {
    final ids = <int>[];
    for (final e in _alreadyAssigned) {
      if (e is! Map) continue;
      if (_asInt(e['status']) == 3) continue;
      final id = _asInt(e['id']);
      if (id != null && id > 0 && !ids.contains(id)) ids.add(id);
    }
    for (final id in _selectionOrder) {
      if (!ids.contains(id)) ids.add(id);
    }
    return ids;
  }

  String _engineerName(int id) {
    for (final e in _alreadyAssigned) {
      if (e is Map && _asInt(e['id']) == id) {
        final name = '${e['name'] ?? ''}'.trim();
        if (name.isNotEmpty) return name;
      }
    }
    for (final e in controller.engineer) {
      if (e is Map && _asInt(e['id']) == id) {
        final name = '${e['name'] ?? ''}'.trim();
        if (name.isNotEmpty) return name;
      }
    }
    return 'Engineer $id';
  }

  void _keepPrimaryValid() {
    final choices = _primaryChoiceIds;
    if (_primaryId != null && choices.contains(_primaryId)) return;
    _primaryId = choices.isEmpty ? null : choices.first;
  }

  int? _asInt(dynamic v) {
    if (v is int) return v;
    return int.tryParse('${v ?? ''}');
  }

  Map<String, dynamic>? _assignedEntry(int id) {
    for (final e in _alreadyAssigned) {
      if (e is! Map) continue;
      final eid = _asInt(e['id']);
      if (eid == id) return Map<String, dynamic>.from(e);
    }
    return null;
  }

  int? _engineerStatus(Map<String, dynamic>? assigned) {
    if (assigned == null) return null;
    return _asInt(assigned['status']);
  }

  /// Pending / approved on THIS service stay locked.
  /// Rejected (3) can be reselected to reassign the same engineer.
  /// Engineers on other services are always available (multi-call).
  bool _isDisabled(int? status) {
    if (status == null) return false;
    if (status == 3) return false; // rejected → allow reassign
    return true; // pending (0) or approved (2)
  }

  (String, Color)? _statusChip(int? status) {
    switch (status) {
      case 2:
        return ('Approved', AppColors.pillGreenFg);
      case 3:
        return ('Rejected · Reassign', AppColors.pillRedFg);
      case 0:
        return ('Pending', AppColors.pillAmberFg);
      case null:
        return null;
      default:
        return ('Assigned', AppColors.pillAmberFg);
    }
  }

  Future<void> _confirmAndAssign(List<Map<String, dynamic>> engineers) async {
    final hasReassign = engineers.any((e) {
      final id = _asInt(e['id']);
      if (id == null) return false;
      return _engineerStatus(_assignedEntry(id)) == 3;
    });

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          hasReassign ? 'Assign / Reassign' : 'Assign Engineers',
          style: GoogleFonts.inter(
              fontSize: 15, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasReassign
                  ? 'Reassign / assign the following engineers to this call?'
                  : 'Assign the following engineers to this call?',
              style: GoogleFonts.inter(fontSize: 13),
            ),
            const SizedBox(height: 8),
            Text(
              'Primary: ${_primaryId == null ? '--' : _engineerName(_primaryId!)}',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            ...engineers.map((e) {
              final id = _asInt(e['id']);
              final wasRejected =
                  id != null && _engineerStatus(_assignedEntry(id)) == 3;
              final primary = id != null && id == _primaryId;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '• ${e['name'] ?? '--'}'
                  '${primary ? ' · Primary' : ' · Secondary'}'
                  '${wasRejected ? ' · reassign' : ''}',
                  style: GoogleFonts.inter(fontSize: 13),
                ),
              );
            }),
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

    if (_locationStatus != 'local' && _locationStatus != 'outstation') {
      CommonStyles.showSnackbar(
        status: false,
        message: 'Choose Local or Outstation.',
      );
      return;
    }

    final body = {
      'service_id': widget.service['id'] ?? widget.service['serviceRequestId'],
      'engineerId': engineers.map((e) => e['id']).toList(),
      'primary_engineer_id': _primaryId,
      'action': hasReassign ? 'Engineers Reassigned' : 'Engineers Assigned',
      'location_status': _locationStatus,
    };

    try {
      LoadingOverlay.show(hasReassign ? 'Reassigning' : 'Updating assignment');
      final response = await controller.assignEngineer(context, body);
      LoadingOverlay.hide();
      if (!mounted) return;
      Navigator.of(context).pop(true);
      CommonStyles.showSnackbar(
        status: response['success'] == true,
        message: response['message']?.toString() ??
            (hasReassign
                ? 'Engineers reassigned.'
                : 'Engineers assigned.'),
      );
      await controller.refreshServiceDashboard(context);
    } catch (_) {
      LoadingOverlay.hide();
      CommonStyles.showSnackbar(
          status: false, message: 'Something went wrong');
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return HwSafeBottom(
      child: Container(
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
            const SizedBox(height: 6),
            Text(
              'Choose an engineer, RSM, NSM, or coordinator, then mark one as primary. Only the primary records the visit. '
              'Secondary engineers can raise spare requests. Rejected engineers can be reassigned.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: AppColors.hwSlate,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            Obx(() {
                return EngineerPickerPanel(
                  engineers: controller.engineer,
                  loading: controller.isLoading1.value,
                  equipmentRegion:
                      '${widget.service['equipment_region'] ?? widget.service['Region'] ?? widget.service['region'] ?? ''}',
                  locationStatus: _locationStatus,
                  onLocationChanged: (v) =>
                      setState(() => _locationStatus = v),
                  selectedIds: _selectedIds,
                  multiSelect: true,
                  onSelect: (id) {
                    if (_isDisabled(_engineerStatus(_assignedEntry(id)))) {
                      return;
                    }
                    setState(() {
                      if (_selectedIds.contains(id)) {
                        _selectedIds.remove(id);
                        _selectionOrder.remove(id);
                      } else {
                        _selectedIds.add(id);
                        _selectionOrder.add(id);
                      }
                      _keepPrimaryValid();
                    });
                  },
                  isDisabled: (id) =>
                      _isDisabled(_engineerStatus(_assignedEntry(id))),
                  trailing: (id) {
                    final chip = _statusChip(_engineerStatus(_assignedEntry(id)));
                    if (chip == null) return null;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: chip.$2.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        chip.$1,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: chip.$2,
                        ),
                      ),
                    );
                  },
                );
            }),
            if (_primaryChoiceIds.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Primary engineer',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hwSlate900,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              ..._primaryChoiceIds.map((id) {
                final selected = id == _primaryId;
                final already = _assignedEntry(id) != null &&
                    !_selectedIds.contains(id);
                return InkWell(
                  onTap: () => setState(() => _primaryId = id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          size: 20,
                          color: selected
                              ? AppColors.primary
                              : AppColors.hwSlate,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _engineerName(id),
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.hwSlate900,
                                ),
                              ),
                              Text(
                                selected
                                    ? 'Records the visit'
                                    : already
                                        ? 'Already on this call'
                                        : 'Secondary · spare requests only',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: AppColors.hwSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Obx(() {
                final loading = controller.isLoading2.value;
                final canAssign = _selectedIds.isNotEmpty &&
                    !loading &&
                    (_locationStatus == 'local' ||
                        _locationStatus == 'outstation');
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
                                  _asInt(e['id']) ?? -1))
                              .map((e) => Map<String, dynamic>.from(e as Map))
                              .toList();
                          picked.sort((a, b) {
                            final ai = _selectionOrder
                                .indexOf(_asInt(a['id']) ?? -1);
                            final bi = _selectionOrder
                                .indexOf(_asInt(b['id']) ?? -1);
                            return (ai < 0 ? 999 : ai)
                                .compareTo(bi < 0 ? 999 : bi);
                          });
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
    ),
    );
  }
}

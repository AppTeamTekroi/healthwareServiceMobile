import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../ManagerController/managerService_controller.dart';
import '../ManagerWidget/PmScheduleSheet.dart';
import '../ManagerWidget/RaiseServiceSheet.dart';

class ManagerEquipmentScreen extends StatefulWidget {
  const ManagerEquipmentScreen({super.key});

  @override
  State<ManagerEquipmentScreen> createState() =>
      _ManagerEquipmentScreenState();
}

class _ManagerEquipmentScreenState extends State<ManagerEquipmentScreen> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  String _query = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.customerEquipments.isEmpty) {
        controller.fetchAllEquipments(context);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.hwBg,
      body: SafeArea(
        child: Column(
          children: [
            
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.hwSlate200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search,
                        size: 18, color: AppColors.hwSlate400),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _query = v.trim()),
                        style: GoogleFonts.inter(
                            fontSize: 13, color: AppColors.hwSlate900),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          isCollapsed: true,
                          hintText: 'Search equipment',
                          hintStyle: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppColors.hwSlate400),
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        child: Icon(Icons.close,
                            size: 16, color: AppColors.hwSlate400),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Obx(() {
                // Touch observables on every path so Obx tracks them.
                final loading = controller.isLoadingEquipments.value;
                final allEquip = controller.customerEquipments;
                if (loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = allEquip
                    .where((e) {
                  if (_query.isEmpty) return true;
                  final hay = '${e['equipment'] ?? ''} '
                          '${e['serial_no'] ?? ''} '
                          '${e['model'] ?? ''}'
                      .toLowerCase();
                  return hay.contains(_query.toLowerCase());
                }).toList();

                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      'No equipment found',
                      style: GoogleFonts.inter(
                          fontSize: 13, color: AppColors.hwSlate),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final e = Map<String, dynamic>.from(items[index] as Map);
                    return _EquipmentCard(data: e);
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerPickerSheet extends StatefulWidget {
  final ManagerServiceController controller;
  const _CustomerPickerSheet({required this.controller});

  @override
  State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
  String _q = '';
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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
            const SizedBox(height: 10),
            Text(
              'Select Customer',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.hwSlate900,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppColors.hwBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, size: 16, color: AppColors.hwSlate400),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      controller: _c,
                      onChanged: (v) => setState(() => _q = v.trim()),
                      style: GoogleFonts.inter(
                          fontSize: 13, color: AppColors.hwSlate900),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isCollapsed: true,
                        hintText: 'Search customer',
                        hintStyle: GoogleFonts.inter(
                            fontSize: 13, color: AppColors.hwSlate400),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: Obx(() {
                if (widget.controller.isLoadingCustomers.value) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final list = widget.controller.customers.where((c) {
                  if (_q.isEmpty) return true;
                  return '${c['name'] ?? ''} ${c['bp_code'] ?? ''}'
                      .toLowerCase()
                      .contains(_q.toLowerCase());
                }).toList();
                if (list.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'No customers found',
                      style: GoogleFonts.inter(
                          fontSize: 13, color: AppColors.hwSlate),
                    ),
                  );
                }
                final showAllRow =
                    _q.isEmpty || 'all customers'.contains(_q.toLowerCase());
                return ListView.separated(
                  shrinkWrap: true,
                  itemCount: list.length + (showAllRow ? 1 : 0),
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: AppColors.hwSlate100),
                  itemBuilder: (context, index) {
                    if (showAllRow && index == 0) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.groups,
                            color: AppColors.primary),
                        title: Text(
                          'All Customers',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        subtitle: Text(
                          'Show every customer\'s equipment',
                          style: GoogleFonts.inter(
                              fontSize: 12, color: AppColors.hwSlate),
                        ),
                        onTap: () => Navigator.of(context)
                            .pop({'id': -1, 'name': 'All Customers'}),
                      );
                    }
                    final c = Map<String, dynamic>.from(
                        list[index - (showAllRow ? 1 : 0)] as Map);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${c['name'] ?? '--'}',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.hwSlate900,
                        ),
                      ),
                      subtitle: c['bp_code'] != null
                          ? Text(
                              '${c['bp_code']}',
                              style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppColors.hwSlate),
                            )
                          : null,
                      onTap: () => Navigator.of(context).pop(c),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _EquipmentCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _EquipmentCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final warranty = data['warranty_status'] == 1;
    final contract = data['contract_status'] == 1 && !warranty;
    final badge = warranty
        ? ('Under Warranty', AppColors.pillGreenBg, AppColors.pillGreenFg)
        : contract
            ? ('Under Contract', AppColors.pillBlueBg, AppColors.pillBlueFg)
            : ('Out of Cover', AppColors.pillAmberBg, AppColors.pillAmberFg);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        // border: Border.all(color: AppColors.hwSlate400),
        border: Border(
          left: BorderSide(
            color: AppColors.hwSlate400,
            width: 2,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${data['equipment'] ?? '--'}',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hwSlate900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: badge.$2,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge.$1,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: badge.$3,
                  ),
                ),
              ),
            ],
          ),
          if (data['customerName'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 2),
              child: Text(
                '${data['customerName']}',
                style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.hwSlate,
                    fontWeight: FontWeight.w500),
              ),
            ),
          const SizedBox(height: 8),
          _row('Model', '${data['model'] ?? '--'}'),
          _row('Serial No', '${data['serial_no'] ?? '--'}'),
          _row('Installation Date',
              '${data['Date_of_installation'] ?? '--'}'),
          // _row('Std. Warranty (Years)',
          //     '${data['standard_warranty_years'] ?? data['standard_warranty'] ?? '--'}'),
          // _row('Extended Warranty (Years)',
          //     '${data['extended_warranty_years'] ?? data['extended_warranty'] ?? '--'}'),
          _row('Warranty End Date', '${data['expiry_of_warranty'] ?? '--'}'),
          _row('Contract Period',
              '${data['contract_period'] ?? data['type_of_contract'] ?? '--'}'),
          _row('Contract End Date', '${data['contract_end_date'] ?? '--'}'),
          // _row('Sales PO (W & Contract)',
          //     '${data['sales_po_tnc'] ?? data['sales_po'] ?? '--'}'),
          // _row('CMC Values (Year-wise)',
          //     '${data['cmc_values'] ?? data['cmc_year_wise'] ?? '--'}'),
          // _row('Free AMC/ALMC/CMC (Years)',
          //     '${data['free_amc_years'] ?? data['free_amc'] ?? '--'}'),
          const SizedBox(height: 10),
          Builder(builder: (ctx) {
            final equipmentId = data['id'] is int
                ? data['id'] as int
                : int.tryParse('${data['id']}');
            final customerId = data['customerId'] is int
                ? data['customerId'] as int
                : int.tryParse('${data['customerId']}');
            return Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: Icon(Icons.event_repeat,
                        size: 16, color: AppColors.primary),
                    label: Text(
                      'Schedule PMS',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    onPressed: () {
                      showModalBottomSheet(
                        context: ctx,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => Padding(
                          padding: EdgeInsets.only(
                              bottom:
                                  MediaQuery.of(ctx).viewInsets.bottom),
                          child: PmScheduleSheet(
                              prefillEquipmentId: equipmentId),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.add_circle_outline,
                        size: 16, color: Colors.white),
                    label: Text(
                      'Raise Service',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    onPressed: () {
                      showModalBottomSheet(
                        context: ctx,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => Padding(
                          padding: EdgeInsets.only(
                              bottom:
                                  MediaQuery.of(ctx).viewInsets.bottom),
                          child: RaiseServiceSheet(
                            prefillCustomerId: customerId,
                            prefillEquipmentId: equipmentId,
                            prefillType: '1',
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Text(
                label,
                style: GoogleFonts.inter(
                    fontSize: 12, color: AppColors.hwSlate),
              ),
            ),
            Expanded(
              flex: 6,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.hwSlate900,
                ),
              ),
            ),
          ],
        ),
      );
}

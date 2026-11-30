import 'dart:io';
import 'package:path/path.dart' as path;
// import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
// import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import 'package:healthware/customerFeatures/controller/service_controller.dart';
import 'package:image_picker/image_picker.dart';

import '../../ui/Buttons/button.dart';
import '../../ui/ResponseDialogBox.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../Engcontroller/enginnerService_controller.dart';
// import 'package:geocoding/geocoding.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:image/image.dart' as img;

class SpareRequest extends StatefulWidget {
  final int serviceId;
  final dynamic data;

  const SpareRequest({Key? key, required this.serviceId, this.data})
      : super(key: key);

  @override
  State<SpareRequest> createState() => _ViewRequestState();
}

bool isLoading = false;

class _ViewRequestState extends State<SpareRequest> {
  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  EnginnerSpareController spareController = Get.put(EnginnerSpareController());
  final TextEditingController _remarksController = TextEditingController();
  final Map<String, TextEditingController> _defectiveController = {};
  final Map<String, TextEditingController> _qtyController = {};
  final Map<String, TextEditingController> _serialOutController = {};
  final Map<String, TextEditingController> _reasonController = {};

  Widget _spareField({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    int minLines = 1,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.hwSlate200),
        borderRadius: BorderRadius.circular(10),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        minLines: minLines,
        maxLines: maxLines,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14, color: Colors.black),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          hintText: hint,
          hintStyle: TextStyle(
            color: AppColors.container,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  void _applySpareSelection(List<Map<String, dynamic>> selected) {
    setState(() {
      selectedSpareIds =
          selected.map((e) => e['id'].toString()).toList();
      // Keep selected maps so chips still resolve after a new SAP search.
      for (final e in selected) {
        final id = e['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        final idx = spareController.spareList
            .indexWhere((x) => x['id']?.toString() == id);
        if (idx >= 0) {
          spareController.spareList[idx] = e;
        } else {
          spareController.spareList.add(e);
        }
      }
      spareImages.removeWhere(
          (key, _) => !selectedSpareIds.contains(key.toString()));
      _defectiveController
          .removeWhere((key, _) => !selectedSpareIds.contains(key));
      _qtyController
          .removeWhere((key, _) => !selectedSpareIds.contains(key));
      _serialOutController
          .removeWhere((key, _) => !selectedSpareIds.contains(key));
      _reasonController
          .removeWhere((key, _) => !selectedSpareIds.contains(key));
    });
  }

  void _removeSpare(String id) {
    setState(() {
      selectedSpareIds.remove(id);
      spareImages.remove(id);
      _defectiveController.remove(id);
      _qtyController.remove(id);
      _serialOutController.remove(id);
      _reasonController.remove(id);
    });
  }

  Map<String, dynamic> get _serviceCover {
    return widget.data is Map
        ? Map<String, dynamic>.from(widget.data)
        : <String, dynamic>{};
  }

  num _spareUnitPrice(Map item) {
    final v = item['price'] ?? item['AvgPrice'] ?? item['price_label'];
    if (v is num) return v;
    return num.tryParse('$v'.replaceAll(',', '').trim()) ?? 0;
  }

  String _spareStockLabel(Map item) {
    final v = item['stock_label'] ??
        item['AvailableStock'] ??
        item['stock'] ??
        item['OnHand'] ??
        item['sap_stock'];
    if (v == null) return '--';
    final s = v.toString().trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return '--';
    final n = num.tryParse(s.replaceAll(',', ''));
    if (n == null) return s;
    return n % 1 == 0 ? n.toInt().toString() : n.toStringAsFixed(2);
  }

  num _qtyFor(String id) {
    final n = num.tryParse(_qtyController[id]?.text.trim() ?? '');
    return (n != null && n > 0) ? n : 1;
  }

  num _lineToPay(Map item, String id) {
    if (!spareIsChargeable(_serviceCover)) return 0;
    return _spareUnitPrice(item) * _qtyFor(id);
  }

  num _totalToPay() {
    num sum = 0;
    for (final id in selectedSpareIds) {
      final item = spareController.spareList.firstWhere(
        (e) => e['id'].toString() == id,
        orElse: () => {'id': id},
      );
      sum += _lineToPay(item, id);
    }
    return sum;
  }

  Future<void> _fetchData() async {
    // Initial SAP catalog (TOP N without search).
    await spareController.SpareList(context);
    await spareController.loadEngineerStock(context);
    if (!mounted) return;
    if (spareController.spareList.isEmpty) {
      CommonStyles.showSnackbar(
        status: false,
        message: spareController.catalogError.value.isNotEmpty
            ? spareController.catalogError.value
            : 'Could not load spare parts from SAP',
      );
    }
  }

  // String? SpareId;
  final ImagePicker _imagePicker = ImagePicker();

  List<String> selectedSpareIds = [];
  Map<String, List<File?>> spareImages = {};

  Future<void> _addSpareImage(String spareId, ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 70,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (image == null || !mounted) return;
      final compressed = await _compressImage(File(image.path));
      if (!mounted) return;
      setState(() {
        spareImages.putIfAbsent(spareId, () => []);
        spareImages[spareId]!.add(compressed);
      });
    } catch (_) {
      if (!mounted) return;
      CommonStyles.showSnackbar(
        status: false,
        message: source == ImageSource.camera
            ? 'Could not open the camera'
            : 'Could not open photos',
      );
    }
  }

  Widget _sheetSection({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.hwSlate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.hwSlate900,
            ),
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.hwSlate),
            ),
          ),
          Text(
            (value == null || value.trim().isEmpty) ? '--' : value,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.hwSlate900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _equipmentSummary() {
    final name = '${widget.data['equipment_name'] ?? '--'}';
    final serial = '${widget.data['serial_no'] ?? '--'}';
    final type = spareRequestTypeLabel(
      widget.data is Map
          ? Map<String, dynamic>.from(widget.data)
          : <String, dynamic>{},
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.hwSlate900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$serial  ·  $type',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppColors.hwSlate,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBar(double width) {
    final canSubmit = selectedSpareIds.isNotEmpty;
    final hint = sparePlaceHint(_serviceCover);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canSubmit)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        spareIsChargeable(_serviceCover)
                            ? 'To pay (Quotation)'
                            : 'To pay',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hwSlate900,
                        ),
                      ),
                    ),
                    Text(
                      formatSpareMoney(_totalToPay()),
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.hwSlate900,
                      ),
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Search and add a spare part to continue',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.hwSlate,
                  ),
                ),
              ),
            ButtonBS(
              title: sparePlaceButtonLabel(_serviceCover),
              textColor: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              width: width,
              height: 48,
              padding: 0,
              backgroundColor:
                  canSubmit ? AppColors.primary : AppColors.hwSlate200,
              borderRadius: 12,
              onPressed: canSubmit ? _placeSpareRequest : null,
            ),
            if (hint.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  hint,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.hwSlate,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _placeSpareRequest() async {
    if (selectedSpareIds.isEmpty) {
      CommonStyles.showSnackbar(
          status: false, message: 'Please select at least one spare part');
      return;
    }
    if (widget.data['Region'] == null &&
        widget.data['equipment_region'] == null &&
        widget.data['region'] == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'Region not fetch for equipment');
      return;
    }
    final missingQty = selectedSpareIds.where((id) {
      final raw = _qtyController[id]?.text.trim() ?? '';
      final n = int.tryParse(raw);
      return n == null || n <= 0;
    }).toList();
    if (missingQty.isNotEmpty) {
      CommonStyles.showSnackbar(
          status: false,
          message: 'Enter a valid quantity for every selected spare');
      return;
    }
    Map<String, dynamic> spareMeta(String id) {
      return spareController.spareList.firstWhere(
        (e) => e['id'].toString() == id,
        orElse: () => {'id': id, 'item': id},
      );
    }

    final quantities = {
      for (var id in selectedSpareIds) id: _qtyController[id]?.text.trim() ?? ''
    };
    final serialOut = {
      for (var id in selectedSpareIds)
        id: _serialOutController[id]?.text.trim() ?? ''
    };
    final reasons = {
      for (var id in selectedSpareIds) id: _reasonController[id]?.text.trim() ?? ''
    };
    final spareItems = {
      for (var id in selectedSpareIds)
        id: (spareMeta(id)['item'] ?? id).toString()
    };
    final itemCodes = {for (var id in selectedSpareIds) id: id};
    final partNos = {
      for (var id in selectedSpareIds)
        id: (spareMeta(id)['partNo'] ?? spareMeta(id)['part_no'] ?? id)
            .toString()
    };
    final prices = {
      for (var id in selectedSpareIds)
        id: spareMeta(id)['price'] ?? spareMeta(id)['AvgPrice']
    };
    final stocks = {
      for (var id in selectedSpareIds)
        id: spareMeta(id)['AvailableStock'] ?? spareMeta(id)['stock']
    };
    final itemGroups = {
      for (var id in selectedSpareIds)
        id: (spareMeta(id)['model'] ?? spareMeta(id)['ItemGroup'] ?? '')
            .toString()
    };
    final frgnNames = {
      for (var id in selectedSpareIds)
        id: (spareMeta(id)['frgn_name'] ?? spareMeta(id)['FrgnName'] ?? '')
            .toString()
    };
    final uoms = {
      for (var id in selectedSpareIds)
        id: (spareMeta(id)['uom'] ?? spareMeta(id)['InvntryUom'] ?? '').toString()
    };
    final body = {
      'service_id': widget.serviceId,
      'spare_id': selectedSpareIds,
      'spare_item': spareItems,
      'item_code': itemCodes,
      'part_no': partNos,
      'sap_price': prices,
      'sap_stock': stocks,
      'sap_item_group': itemGroups,
      'sap_frgn_name': frgnNames,
      'sap_uom': uoms,
      'sap_doc_type': spareEffectiveDocType(_serviceCover),
      'remark': reasons,
      'equipmentId': widget.data['equipmentId'],
      'defective_sr_no': serialOut,
      'new_spare_sno': const <String, String>{},
      'quantity': quantities,
      'reason': reasons,
      'region': widget.data['Region'] ??
          widget.data['equipment_region'] ??
          widget.data['region']
    };

    try {
      spareController.isLoading3.value = true;
      LoadingOverlay.show('Requesting for Spare');
      final response =
          await spareController.StoreSpareRequest(context, body, spareImages);
      if (!mounted) return;
      if (response.isNotEmpty && response['success'] == true) {
        spareController.isLoading3.value = false;
        LoadingOverlay.hide();
        await spareController.refreshSpareListing(context);
        if (!mounted) return;
        Navigator.of(context).pop(true);
        CommonStyles.showSnackbar(
            status: response['success'], message: response['message']);
      } else {
        LoadingOverlay.hide();
        spareController.isLoading3.value = false;
        CommonStyles.showSnackbar(
            status: false,
            message: (response['message'] ?? 'Something went wrong').toString());
      }
    } catch (e) {
      LoadingOverlay.hide();
      spareController.isLoading3.value = false;
      CommonStyles.showSnackbar(status: false, message: 'Something went wrong');
    }
  }

  int _intOf(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    return int.tryParse('${v ?? ''}') ?? fallback;
  }

  Future<void> _useFromStock(Map<String, dynamic> row) async {
    final code = '${row['item_code'] ?? ''}'.trim();
    final max = _intOf(row['qty']);
    if (code.isEmpty || max < 1) return;

    final qtyCtrl = TextEditingController(text: '1');
    final serialOutCtrl = TextEditingController();
    final picked = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Use holding stock'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${row['spare_item'] ?? code}\nAvailable: $max'),
            const SizedBox(height: 10),
            TextField(
              controller: qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Quantity to use',
                isDense: true,
              ),
            ),
            TextField(
              controller: serialOutCtrl,
              decoration: const InputDecoration(
                labelText: 'Defective serial (old)',
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final n = int.tryParse(qtyCtrl.text.trim()) ?? 0;
              Navigator.of(ctx).pop({
                'qty': n,
                'defective_sr_no': serialOutCtrl.text.trim(),
              });
            },
            child: Text('Use', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
    if (picked == null || !mounted) {
      qtyCtrl.dispose();
      serialOutCtrl.dispose();
      return;
    }
    final qty = picked['qty'] is int
        ? picked['qty'] as int
        : int.tryParse('${picked['qty']}') ?? 0;
    final serialOut = '${picked['defective_sr_no'] ?? ''}'.trim();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    qtyCtrl.dispose();
    serialOutCtrl.dispose();
    if (!mounted) return;
    if (qty < 1 || qty > max) {
      CommonStyles.showSnackbar(
        status: false,
        message: 'Enter a quantity between 1 and $max',
      );
      return;
    }

    try {
      LoadingOverlay.show('Using holding stock');
      final cover = widget.data is Map
          ? Map<String, dynamic>.from(widget.data)
          : <String, dynamic>{};
      final eqId = cover['equipmentId'] ?? cover['equipment_id'];
      final response = await spareController.ConsumeFromStock(context, {
        'service_id': widget.serviceId,
        'item_code': code,
        'quantity': qty,
        'defective_sr_no': serialOut,
        'sap_doc_type': spareEffectiveDocType(_serviceCover),
        if (eqId != null) 'equipmentId': eqId,
      });
      LoadingOverlay.hide();
      if (!mounted) return;
      CommonStyles.showSnackbar(
        status: response['success'] == true,
        message: response['message']?.toString() ??
            (response['success'] == true
                ? 'Used from stock'
                : 'Could not use stock'),
      );
      if (response['success'] == true) {
        await spareController.loadEngineerStock(context);
        await spareController.refreshSpareListing(context);
        if (mounted) Navigator.of(context).pop(true);
      }
    } catch (_) {
      LoadingOverlay.hide();
      if (mounted) {
        CommonStyles.showSnackbar(
            status: false, message: 'Something went wrong');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final type = spareRequestTypeLabel(
      widget.data is Map
          ? Map<String, dynamic>.from(widget.data)
          : <String, dynamic>{},
    );
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final mq = MediaQuery.of(ctx);
        final maxH = mq.size.height - mq.viewInsets.bottom - 24;
        final height = maxH < 360 ? maxH : (mq.size.height * 0.82).clamp(360.0, maxH);
        return Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                height: 4,
                width: 40,
                decoration: BoxDecoration(
                  color: AppColors.hwSlate200,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: Center(
                child: Text(
                  'Spare $type Request',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: AppColors.hwSlate900,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                physics: const BouncingScrollPhysics(),
                children: [
                  _equipmentSummary(),
                  Obx(() {
                    final stock = spareController.engineerStock
                        .where((e) => _intOf(e['qty']) > 0)
                        .toList();
                    if (stock.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My holding stock',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.hwSlate900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Use leftover parts on this service without NSM approval.',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.hwSlate,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final row in stock)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.hwSlate200),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${row['spare_item'] ?? row['item_code'] ?? 'Spare'}',
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          '${row['item_code'] ?? ''}  ·  Hold ${_intOf(row['qty'])}',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: AppColors.hwSlate,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => _useFromStock(row),
                                    child: const Text('Use here'),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  }),

                      Text(
                        'Spare parts',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hwSlate900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Obx(() {
                        if (spareController.isLoadingCatalog.value) {
                          return Container(
                            height: 56,
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.hwSlate200),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Loading spare parts…',
                              style: GoogleFonts.inter(
                                  fontSize: 13, color: AppColors.hwSlate),
                            ),
                          );
                        }
                        final items = spareController.spareList.toList();
                        return DropdownSearch<Map<String, dynamic>>.multiSelection(
                          items: (filter, _) async {
                            // Live SAP search as user types (min 2 chars), else initial TOP list.
                            final q = filter.trim();
                            if (q.length >= 2) {
                              return await spareController.SearchSpares(context, q);
                            }
                            if (spareController.spareList.isEmpty &&
                                spareController.catalogError.value.isEmpty) {
                              await spareController.SpareList(context);
                            }
                            return spareController.spareList.toList();
                          },
                          selectedItems: items
                              .where((item) => selectedSpareIds
                                  .contains(item['id'].toString()))
                              .toList(),
                          itemAsString: (item) {
                            final code = (item['item_code'] ?? item['id'] ?? '')
                                .toString();
                            final part = (item['partNo'] ?? item['part_no'] ?? '')
                                .toString()
                                .trim();
                            final name = (item['item'] ?? '').toString();
                            final bits = <String>[
                              if (name.isNotEmpty) name,
                              if (part.isNotEmpty) part,
                              if (code.isNotEmpty && code != part) code,
                            ];
                            return bits.isEmpty ? code : bits.join(' · ');
                          },
                          compareFn: (a, b) =>
                              a['id']?.toString() == b['id']?.toString() ||
                              a['item_code']?.toString() ==
                                  b['item_code']?.toString(),
                          popupProps: MultiSelectionPopupProps.modalBottomSheet(
                            showSearchBox: true,
                            showSelectedItems: true,
                            disableFilter: true,
                            cacheItems: false,
                            constraints: BoxConstraints(
                              maxHeight: height * 0.72,
                            ),
                            searchFieldProps: TextFieldProps(
                              decoration: InputDecoration(
                                hintText: 'Search by part no, SAP code, or name',
                                hintStyle: GoogleFonts.inter(fontSize: 13),
                                prefixIcon: const Icon(Icons.search, size: 20),
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                              ),
                            ),
                            emptyBuilder: (context, search) => Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    spareController.catalogError.value.isNotEmpty
                                        ? spareController.catalogError.value
                                        : (search.trim().length < 2
                                            ? 'Type at least 2 characters to search SAP'
                                            : 'No spare parts found'),
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                        fontSize: 13,
                                        color: AppColors.hwSlate),
                                  ),
                                  const SizedBox(height: 8),
                                  TextButton.icon(
                                    onPressed: () async {
                                      final q = search.trim();
                                      if (q.length >= 2) {
                                        await spareController.SearchSpares(
                                            context, q);
                                      } else {
                                        await spareController.SpareList(context);
                                      }
                                    },
                                    icon: const Icon(Icons.refresh, size: 16),
                                    label: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                            checkBoxBuilder: (context, item, isDisabled, isSelected) =>
                                const SizedBox.shrink(),
                            itemBuilder:
                                (context, item, isDisabled, isSelected) {
                              final code = (item['item_code'] ??
                                      item['ItemCode'] ??
                                      item['id'] ??
                                      '--')
                                  .toString();
                              final part = (item['partNo'] ??
                                      item['part_no'] ??
                                      item['SuppCatNum'] ??
                                      '')
                                  .toString()
                                  .trim();
                              final name =
                                  (item['item'] ?? item['ItemName'] ?? '--')
                                      .toString();
                              return Container(
                                width: double.infinity,
                                margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                                padding: const EdgeInsets.fromLTRB(
                                    12, 10, 12, 10),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFF8FAFC)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary.withOpacity(0.4)
                                        : AppColors.hwSlate200,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 1),
                                      child: Icon(
                                        isSelected
                                            ? Icons.check_box
                                            : Icons.check_box_outline_blank,
                                        size: 22,
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.hwSlate400,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: GoogleFonts.inter(
                                              color: AppColors.hwSlate900,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                              height: 1.35,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          if (part.isNotEmpty)
                                            Text(
                                              'Part no: $part',
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          if (code.isNotEmpty && code != part)
                                            Text(
                                              'SAP: $code',
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.hwSlate,
                                              ),
                                            ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Available: ${_spareStockLabel(item)}   ·   Price: ${formatSpareMoney(_spareUnitPrice(item))}',
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.hwSlate,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                            validationBuilder: (_, __) =>
                                const SizedBox.shrink(),
                            onItemAdded: (selected, added) =>
                                _applySpareSelection(selected),
                            onItemRemoved: (selected, removed) =>
                                _applySpareSelection(selected),
                          ),
                          dropdownBuilder: (context, selectedItems) {
                            return Text(
                              selectedSpareIds.isEmpty
                                  ? 'Search by part no, code, or name'
                                  : 'Add another spare',
                              style: GoogleFonts.inter(
                                color: AppColors.hwSlate,
                                fontSize: 14,
                              ),
                            );
                          },
                          decoratorProps: DropDownDecoratorProps(
                            decoration: InputDecoration(
                              hintText: '',
                              prefixIcon: Icon(Icons.search,
                                  size: 20, color: AppColors.hwSlate),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: AppColors.hwSlate200),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: AppColors.hwSlate200),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: AppColors.primary),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                            ),
                          ),
                          onSelected: _applySpareSelection,
                        );
                      }),

                      if (selectedSpareIds.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 28),
                          child: Center(
                            child: Text(
                              'Search SAP and add the parts you need.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppColors.hwSlate,
                              ),
                            ),
                          ),
                        ),

                      if (selectedSpareIds.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: selectedSpareIds.map((id) {
                            final item = spareController.spareList.firstWhere(
                              (e) => e['id'].toString() == id,
                              orElse: () => {
                                'id': id,
                                'item': id,
                                'item_code': id,
                              },
                            );
                            final List<File?> imageList = spareImages[id] ?? [];


                            _defectiveController.putIfAbsent(
                                id, () => TextEditingController());
                            _qtyController.putIfAbsent(
                                id, () => TextEditingController(text: '1'));
                            _serialOutController.putIfAbsent(
                                id, () => TextEditingController());
                            _reasonController.putIfAbsent(
                                id, () => TextEditingController());

                            return Padding(
                              padding:
                                  const EdgeInsets.only(bottom: 10.0),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.hwSlate200),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                (item['item'] ?? '--')
                                                    .toString(),
                                                style: GoogleFonts.inter(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    height: 1.35,
                                                    color:
                                                        AppColors.hwSlate900),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Part no: ${item['partNo'] ?? item['part_no'] ?? item['item_code'] ?? item['id'] ?? '--'}',
                                                style: GoogleFonts.inter(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                              if ('${item['item_code'] ?? item['id'] ?? ''}'
                                                      .trim()
                                                      .isNotEmpty &&
                                                  '${item['item_code'] ?? item['id']}' !=
                                                      '${item['partNo'] ?? item['part_no'] ?? ''}')
                                                Text(
                                                  'SAP: ${item['item_code'] ?? item['id']}',
                                                  style: GoogleFonts.inter(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors.hwSlate,
                                                  ),
                                                ),
                                              const SizedBox(height: 8),
                                              _infoRow(
                                                'Qty available',
                                                _spareStockLabel(item),
                                              ),
                                              _infoRow(
                                                'Price',
                                                formatSpareMoney(
                                                    _spareUnitPrice(item)),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                              minWidth: 32, minHeight: 32),
                                          onPressed: () => _removeSpare(id),
                                          icon: Icon(Icons.close,
                                              size: 18,
                                              color: AppColors.hwSlate),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          width: width * 0.22,
                                          child: _spareField(
                                            controller: _qtyController[id]!,
                                            hint: 'Qty *',
                                            keyboardType:
                                                TextInputType.number,
                                            onChanged: (_) => setState(() {}),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _spareField(
                                            controller:
                                                _serialOutController[id]!,
                                            hint: 'Defective serial (old)',
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            spareIsChargeable(_serviceCover)
                                                ? 'Price to pay (Quotation)'
                                                : 'Price to pay',
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.hwSlate,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          formatSpareMoney(
                                              _lineToPay(item, id)),
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.hwSlate900,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    // Reason / Remarks
                                    _spareField(
                                      controller: _reasonController[id]!,
                                      hint: 'Reason / Remarks',
                                      minLines: 1,
                                      maxLines: 2,
                                    ),
                                    const SizedBox(height: 8),
                                    // Images row
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (imageList.length < 2)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                right: 8.0),
                                            child: Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: [
                                                OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _addSpareImage(
                                                          id,
                                                          ImageSource.gallery),
                                                  icon: const Icon(
                                                      Icons.file_upload,
                                                      size: 16),
                                                  label: const Text('Upload'),
                                                  style:
                                                      OutlinedButton.styleFrom(
                                                    foregroundColor:
                                                        AppColors.primary,
                                                    side: BorderSide(
                                                        color:
                                                            AppColors.primary),
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                    ),
                                                  ),
                                                ),
                                                OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _addSpareImage(
                                                          id,
                                                          ImageSource.camera),
                                                  icon: const Icon(
                                                      Icons
                                                          .photo_camera_outlined,
                                                      size: 16),
                                                  label:
                                                      const Text('Capture'),
                                                  style:
                                                      OutlinedButton.styleFrom(
                                                    foregroundColor:
                                                        AppColors.primary,
                                                    side: BorderSide(
                                                        color:
                                                            AppColors.primary),
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        if (imageList.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 8),
                                            child: Wrap(
                                              spacing: 6,
                                              runSpacing: 6,
                                              children:
                                                  imageList.map((image) {
                                                return Stack(
                                                  alignment: Alignment.topRight,
                                                  children: [
                                                    ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              4),
                                                      child: Image.file(
                                                        image!,
                                                        height: 60,
                                                        width: 60,
                                                        fit: BoxFit.cover,
                                                      ),
                                                    ),
                                                    GestureDetector(
                                                      onTap: () {
                                                        setState(() {
                                                          spareImages[id]!
                                                              .remove(image);
                                                          if (spareImages[id]!
                                                              .isEmpty) {
                                                            spareImages
                                                                .remove(id);
                                                          }
                                                        });
                                                      },
                                                      child: Container(
                                                        decoration:
                                                            BoxDecoration(
                                                          shape: BoxShape.circle,
                                                          color: Colors.black
                                                              .withOpacity(0.5),
                                                        ),
                                                        child: const Icon(
                                                          Icons.close,
                                                          color: Colors.white,
                                                          size: 16,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                      //  if (filePicked)
                      // Column(
                      //   crossAxisAlignment: CrossAxisAlignment.start,
                      //   children: selectedFile.map((file) => Padding(
                      //     padding: const EdgeInsets.symmetric(vertical: 1.0),
                      //     child: Row(
                      //       children: [
                      //         IconButton(onPressed: (){
                      //
                      //           setState(() {
                      //             selectedFile.remove(file);
                      //             if (selectedFile.isEmpty) {
                      //               filePicked = false;
                      //             }
                      //           });
                      //
                      //         }, icon: Icon(Icons.close,size: 17,)),
                      //         Expanded(
                      //           child: Text(path.basename(file.path),maxLines: 1,overflow: TextOverflow.fade,),
                      //         ),
                      //       ],
                      //     ),
                      //   )).toList(),
                      // ),
                ],
              ),
            ),
            _actionBar(width),
          ],
        ),
    );
      },
    );
  }

  Future<File> _compressImage(File file) async {
    try {
      print("Original Image Size: ${file.lengthSync() / 1024} KB");
      final imageBytes = await file.readAsBytes();
      img.Image? image = img.decodeImage(imageBytes);

      if (image == null) {
        throw Exception("Failed to decode image");
      }

      // Resize the image (optional)
      img.Image resizedImage = img.copyResize(image, width: 800);

      // Compress image
      final compressedBytes = img.encodeJpg(resizedImage,
          quality: 80); // Use realistic quality level

      // Generate unique filename
      final tempDir = Directory.systemTemp;
      final uniqueFileName =
          '${DateTime.now().millisecondsSinceEpoch}_${path.basename(file.path)}';
      final tempFile = File('${tempDir.path}/$uniqueFileName');
      await tempFile.writeAsBytes(compressedBytes);

      print("Compressed Image Size: ${tempFile.lengthSync() / 1024} KB");

      return tempFile;
    } catch (e) {
      print("Error compressing image: $e");
      return file;
    }
  }
}

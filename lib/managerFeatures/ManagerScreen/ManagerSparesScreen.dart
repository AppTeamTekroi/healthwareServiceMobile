import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/core/logindetail.dart';
import 'package:healthware/enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../customerFeatures/controller/service_controller.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../ManagerController/managerService_controller.dart';
import 'ServiceDetailScreen.dart';

const _kCardBorder = Color(0xFFE2E8F0);
const _kHairline = Color(0xFFF1F5F9);
const _kRadius = 10.0;

class ManagerSparesScreen extends StatefulWidget {
  const ManagerSparesScreen({super.key});

  @override
  State<ManagerSparesScreen> createState() => _SparesScreenState();
}

class _SparesScreenState extends State<ManagerSparesScreen> {
  final EnginnerSpareController spareController =
      Get.put(EnginnerSpareController());
  final ServiceController serviceController1 = Get.put(ServiceController());
  final ManagerServiceController serviceController =
      Get.put(ManagerServiceController());

  int? role;
  int? selectedStatusCode;
  int? _expandedIndex;
  final Set<int> _imageOpenIdx = {};
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final Map<int, String> statusFilters = const {
    0: 'Pending',
    1: 'Approved',
    2: 'Rejected',
    3: 'RMA Generated',
    4: 'RMA Closed',
  };

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    final user = await LoginHelper.getUser();
    if (!mounted) return;
    setState(() => role = user['role']);
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  Future<void> handleSpareStatus(
      int id, int status, int service, int engineer, int equid) async {
    try {
      LoadingOverlay.show('Updating your approval');
      final body = jsonEncode({
        'id': id,
        'service_id': service,
        'status': status,
        'engineer': engineer,
        'equipmentId': equid,
      });
      final response =
          await spareController.UpdateSpareRequest(context, body);
      LoadingOverlay.hide();
      if (!mounted) return;
      if (response.isNotEmpty) {
        CommonStyles.showSnackbar(
          status: response['success'] == true,
          message: response['message']?.toString() ??
              (response['success'] == true
                  ? 'Updated'
                  : 'Something went wrong'),
        );
        if (response['success'] == true) {
          spareController.RequestedSpares(context, null);
        }
      } else {
        CommonStyles.showSnackbar(
            status: false, message: 'Something went wrong');
      }
    } catch (_) {
      LoadingOverlay.hide();
      if (!mounted) return;
      CommonStyles.showSnackbar(
          status: false, message: 'Something went wrong');
    }
  }

  ({String label, Color bg, Color fg}) _statusBadge(int? s) {
    switch (s) {
      case 1:
        return (
          label: 'APPROVED',
          bg: AppColors.pillGreenBg,
          fg: AppColors.pillGreenFg
        );
      case 2:
        return (
          label: 'REJECTED',
          bg: AppColors.pillRedBg,
          fg: AppColors.pillRedFg
        );
      case 3:
        return (
          label: 'RMA GENERATED',
          bg: AppColors.pillBlueBg,
          fg: AppColors.pillBlueFg
        );
      case 4:
        return (
          label: 'RMA CLOSED',
          bg: AppColors.hwSlate100,
          fg: AppColors.hwSlate
        );
      default:
        return (
          label: 'PENDING',
          bg: AppColors.pillAmberBg,
          fg: AppColors.pillAmberFg
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.hwBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              _filterBar(),
              const SizedBox(height: 10),
              Expanded(child: _list()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterBar() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(_kRadius),
              border: Border.all(color: _kCardBorder),
            ),
            child: Row(
              children: [
                Icon(Icons.search,
                    size: 18, color: AppColors.hwSlate400),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) =>
                        setState(() => _searchQuery = v.trim()),
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.hwSlate900,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isCollapsed: true,
                      hintText: 'Search spares',
                      hintStyle: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.hwSlate400,
                      ),
                    ),
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    child: Icon(Icons.close,
                        size: 16, color: AppColors.hwSlate400),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(_kRadius),
            border: Border.all(color: _kCardBorder),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: selectedStatusCode,
              iconEnabledColor: AppColors.hwSlate400,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.hwSlate,
              ),
              items: [
                DropdownMenuItem<int>(
                  value: null,
                  child: Text('All',
                      style: GoogleFonts.inter(
                          fontSize: 13, color: AppColors.hwSlate)),
                ),
                ...statusFilters.entries.map(
                  (entry) => DropdownMenuItem<int>(
                    value: entry.key,
                    child: Text(entry.value),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => selectedStatusCode = v),
              hint: Text(
                'All',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: AppColors.hwSlate,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _list() {
    return Obx(() {
      if (spareController.isLoading.value) {
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.3,
          child: CommonStyles.shimmerWidget(),
        );
      }

      final q = _searchQuery.toLowerCase();
      final list = spareController.filteredList.where((p) {
        if (selectedStatusCode != null && p['status'] != selectedStatusCode) {
          return false;
        }
        if (q.isNotEmpty) {
          final hay = [
            p['equipment'],
            p['spare_item'],
            p['model'],
            p['partNo'],
            p['region'],
            p['remark'],
            p['defective_sr_no'],
          ].map((e) => '${e ?? ''}'.toLowerCase()).join(' ');
          if (!hay.contains(q)) return false;
        }
        return true;
      }).toList();

      if (spareController.errorMessage.isNotEmpty) {
        return Center(
          child: Text(
            'Something went wrong',
            style: GoogleFonts.inter(
                fontSize: 14, color: AppColors.hwSlate),
          ),
        );
      }

      if (list.isEmpty) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inventory_2_outlined,
                  size: 40, color: AppColors.hwSlate400),
              const SizedBox(height: 8),
              Text(
                'No spare requests available',
                style: GoogleFonts.inter(
                    fontSize: 14, color: AppColors.hwSlate),
              ),
            ],
          ),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.only(bottom: 12),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _spareCard(list[index], index),
      );
    });
  }

  // ───────────── Card ─────────────
  Widget _spareCard(Map product, int index) {
    final status = (product['status'] is int)
        ? product['status'] as int
        : int.tryParse('${product['status']}') ?? 0;
    final badge = _statusBadge(status);
    final isExpanded = _expandedIndex == index;
    final imagesOpen = _imageOpenIdx.contains(index);

    List<String> imageList = const [];
    if (product['image'] != null && '${product['image']}'.isNotEmpty) {
      try {
        imageList = List<String>.from(json.decode(product['image']));
      } catch (_) {
        imageList = const [];
      }
    }

    final warranty = product['warranty_status'] == 1;
    final contract =
        product['warranty_status'] == 0 && product['contract_status'] == 1;

    return InkWell(
      borderRadius: BorderRadius.circular(_kRadius),
      onTap: () {
        setState(() {
          _expandedIndex = isExpanded ? null : index;
        });
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kCardBorder),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${product['equipment'] ?? '--'}',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hwSlate900,
                  ),
                ),
                const SizedBox(width: 14),


                _pill("Zone : ${product['region'] ?? '--'}", bg: AppColors.pillBlueBg, fg: AppColors.pillBlueFg),

                Spacer(),
                _pill(badge.label, bg: badge.bg, fg: badge.fg),
              ],
            ),

            // ── Coverage tag (warranty / contract) ──
            if (warranty || contract) ...[
              const SizedBox(height: 8),


                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: [
                        if (warranty)

                          Text(
                        warranty
                        ? 'UNDER WARRANTY'
                            : '${product['type_of_contract'] ?? 'UNDER CONTRACT'}'
                           .toUpperCase(),
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          'Valid till ${product['expiry_of_warranty'] ?? '--'}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.hwSlate,
                          ),
                        ),
                      ],
                    ),

            ],

            const SizedBox(height: 12),
            const Divider(height: 1, color: _kHairline),
            const SizedBox(height: 10),

            // ── Core kv rows ──
            _kv('Spare Item', '${product['spare_item'] ?? '--'}'),
            _kv('Model', '${product['model'] ?? '--'}'),
            _kv('Part No', '${product['partNo'] ?? '--'}'),

            // ── Expanded ──
            if (isExpanded) ...[
              _kv('Remarks', '${product['remark'] ?? '--'}'),
              _kv('Requested On', '${product['created_at'] ?? '--'}'),
              _kv('Defective SNo',
                  '${product['defective_sr_no'] ?? '--'}'),
              _kv('Spare Usage', '${product['spare_usage'] ?? '--'}'),
              const SizedBox(height: 10),
              _detailsLink(product, index),
              const SizedBox(height: 10),
              _actionsRow(product, status, imageList),
              if (imagesOpen && imageList.isNotEmpty) ...[
                const SizedBox(height: 10),
                _images(imageList),
              ],
            ] else
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tap to view details',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.hwSlate400,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Icon(Icons.keyboard_arrow_down_rounded,
                        size: 20, color: AppColors.hwSlate400),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _actionsRow(
      Map product, int status, List<String> imageList) {
    final actions = <Widget>[];

    if (status == 0 && role == 4) {
      actions.add(_actionButton(
        label: 'Approve',
        bg: AppColors.pillGreenFg,
        fg: Colors.white,
        icon: Icons.check_rounded,
        onTap: () => handleSpareStatus(
          product['id'],
          1,
          product['service_id'],
          product['enginnerId'],
          product['equipmentId'],
        ),
      ));
      actions.add(const SizedBox(width: 8));
      actions.add(_actionButton(
        label: 'Reject',
        bg: Colors.white,
        fg: AppColors.pillRedFg,
        border: AppColors.pillRedFg,
        icon: Icons.close_rounded,
        onTap: () => handleSpareStatus(
          product['id'],
          2,
          product['service_id'],
          product['enginnerId'],
          product['equipmentId'],
        ),
      ));
    } else if (status == 1 && role == 3) {
      actions.add(_actionButton(
        label: 'Approve RMA',
        bg: AppColors.primary,
        fg: Colors.white,
        icon: Icons.assignment_turned_in_outlined,
        onTap: () => handleSpareStatus(
          product['id'],
          3,
          product['service_id'],
          product['enginnerId'],
          product['equipmentId'],
        ),
      ));
      actions.add(const SizedBox(width: 8));
      actions.add(_actionButton(
        label: 'Reject RMA',
        bg: Colors.white,
        fg: AppColors.pillRedFg,
        border: AppColors.pillRedFg,
        icon: Icons.cancel_outlined,
        onTap: () => handleSpareStatus(
          product['id'],
          4,
          product['service_id'],
          product['enginnerId'],
          product['equipmentId'],
        ),
      ));
    }

    final imagesBtn = imageList.isNotEmpty
        ? IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: _imageOpenIdx.contains(_expandedIndex)
                ? 'Hide attachments'
                : 'View attachments',
            icon: Icon(
              _imageOpenIdx.contains(_expandedIndex)
                  ? Icons.image
                  : Icons.image_outlined,
              size: 20,
              color: AppColors.pillBlueFg,
            ),
            onPressed: () {
              setState(() {
                final i = _expandedIndex ?? -1;
                if (_imageOpenIdx.contains(i)) {
                  _imageOpenIdx.remove(i);
                } else {
                  _imageOpenIdx.add(i);
                }
              });
            },
          )
        : null;

    return Row(
      children: [
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: actions,
          ),
        ),
        if (imagesBtn != null) imagesBtn,
      ],
    );
  }

  Widget _detailsLink(Map product, int index) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () async {
        try {
          LoadingOverlay.show('Loading details');
          await serviceController1.getWorkflow(context, product['service_id']);
          await serviceController.serviceList(context, product['service_id']);
          final list = serviceController.filteredList;
          LoadingOverlay.hide();
          if (!mounted) return;
          if (list.isNotEmpty) {
            final result = list.first;
            if (result is Map && result.isNotEmpty) {
              await Get.to(() =>
                  ServiceDetailScreen(data: Map<String, dynamic>.from(result)));
              if (!mounted) return;
              await spareController.RequestedSpares(context, null);
            }
          } else {
            CommonStyles.showSnackbar(
                status: false, message: 'No service details found');
          }
        } catch (_) {
          LoadingOverlay.hide();
          if (!mounted) return;
          CommonStyles.showSnackbar(
              status: false, message: 'Something went wrong');
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'View Service Details',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.pillBlueFg,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_forward_rounded,
                size: 14, color: AppColors.pillBlueFg),
          ],
        ),
      ),
    );
  }

  Widget _images(List<String> imageList) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: imageList.map((imgUrl) {
        return GestureDetector(
          onTap: () => _launchURL(imgUrl),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              imgUrl,
              height: 64,
              width: 64,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.hwSlate100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.broken_image_outlined,
                    color: AppColors.hwSlate400),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ───────────── Primitives ─────────────
  Widget _pill(String label, {required Color bg, required Color fg}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _coverageTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.pillRedBg,
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required Color bg,
    required Color fg,
    required IconData icon,
    Color? border,
    VoidCallback? onTap,
  }) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: border != null ? Border.all(color: border) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kv(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.hwSlate,
              ),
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
}

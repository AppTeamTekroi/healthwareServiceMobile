import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/controller/equipment_controller.dart';
import 'package:healthware/customerFeatures/equipmentWidget/ProductWidget.dart';
import 'package:healthware/customerFeatures/equipmentWidget/ServiceRequest.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import '../../Login/login_controller.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/headers.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/richtext.dart';
import '../equipmentWidget/ServiceHistory.dart';

class EquipmentScreen extends StatefulWidget {
  const EquipmentScreen({super.key});

  @override
  State<EquipmentScreen> createState() => _EquipmentScreenState();
}

class _EquipmentScreenState extends State<EquipmentScreen> {
 //  void initState() {
 //    super.initState();
 // //   _fetchData();
 //  }
 //  Future<void> _fetchData() async {
 //  //  await equipmentController.equipmentList();
 //
 //  }
  void showBottomSheetWidget(BuildContext context, Widget childWidget) {
    showModalBottomSheet(
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: childWidget,
      ),
    );
  }

  final EquipmentController equipmentController = Get.find<EquipmentController>(); // ✅ Use Get.find()
  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              // SizedBox(
              //   height: h * 0.019,
              // ),
             // CommonHeader(),

              // SizedBox(
              //   height: h * 0.012,
              // ),
              // Row(
              //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //   children: [
                  // Text(
                  //   "Equipment List",
                  //   style: GoogleFonts.roboto(
                  //       fontWeight: FontWeight.w700, fontSize: 16,color: Colors.white),
                  // ),
                  // Container(
                  //   decoration: BoxDecoration(
                  //       borderRadius: BorderRadius.circular(7),
                  //       color: AppColors.primary),
                  //   child: Icon(
                  //     Icons.add,
                  //     size: 24,
                  //     color: Colors.white,
                  //   ),
                  // ),
              //   ],
              // ),
            //  SizedBox(height: h * 0.015),
              // Card(
              //   elevation: 0.5,
              //   color: Colors.white,
              //
              //   shape:  RoundedRectangleBorder(
              //     borderRadius: BorderRadius.circular(22.0),
              //   ),
              //   child:

                // Container(
                //   // margin: EdgeInsets.only(right: 0, left: 0),
                //   // decoration: BoxDecoration(
                //   //   // color: AppColors.primary,
                //   //    color: Colors.white,
                //   //   borderRadius: BorderRadius.circular(30),
                //   // //  border: Border.all(color: Colors.grey.shade300),
                //   // ),
                //
                //   child: Padding(
                //     padding: const EdgeInsets.only(left: 10, right: 5),
                //     child: TextField(
                //       decoration: InputDecoration(
                //           prefixIcon: Icon(Icons.search_sharp,
                //               color: Color(0xFF6B7f80), size: 29),
                //           hintText: "Search ",
                //           hintStyle: GoogleFonts.roboto(
                //               fontSize: 18, fontWeight: FontWeight.w400),
                //           border: InputBorder.none,
                //           // suffixIcon: Icon(
                //           //   Icons.tune,
                //           //   color: Color(0xFFCDD4D4),
                //           //   size: 29,
                //           // ),
                //         suffixIcon: Obx(
                //               () => equipmentController.filteredList.isNotEmpty
                //               ? Padding(
                //             padding: const EdgeInsets.only(top: 15),
                //             child: Padding(
                //               padding: const EdgeInsets.only(left: 8, right: 8),
                //               child: Text(
                //                 'Search',
                //                 style: TextStyle(fontSize: 15),
                //               ),
                //             ),
                //           )
                //               : Icon(
                //             Icons.tune,
                //             color:Color(0xFFCDD4D4),
                //                 size: 29,
                //           ),
                //         ),
                //       ),
                //       onChanged: (val) {
                //         print(';hitting in page');
                //
                //         //if (val.length > 5) {
                //         //  equipmentController.searchEquipmentByName.value = val;
                //           equipmentController.searchEquipmentByName(val);
                //
                //           //  _fetchData();
                //        // }
                //         // customerController.filteredcust.value = customerController.customerslist
                //         // .where((item) => item["card_name"]
                //         // .toLowerCase()
                //         // .contains(val.toLowerCase()))
                //         // .toList();
                //       },
                //       //   customerController.searchProductByName(val);
                //       // },
                //     ),
                //   ),
                //   // actions: [
                //   //  // if (widget.customerId != null)
                //   //     Padding(
                //   //       padding: const EdgeInsets.only(right: 15),
                //   //       child: GestureDetector(
                //   //         child: FaIcon(
                //   //           FontAwesomeIcons.barcode,
                //   //           color: Colors.black,
                //   //         ),
                //   //       ),
                //   //     ),
                //   //  // if (widget.customerId != null)
                //   //     Padding(
                //   //       padding: const EdgeInsets.only(right: 10),
                //   //       child: GestureDetector(
                //   //         onTap: () {
                //   //           //   Get.to(() => CartScreen(customerId: widget.customerId));
                //   //         },
                //   //         child: Icon(
                //   //           Icons.shopping_cart_outlined,
                //   //           color: Colors.black,
                //   //         ),
                //   //       ),
                //   //     ),
                //   // ],
                // ),
           //   ),
             // SizedBox(height: h * 0.015),
              Obx(() {
                final loading = equipmentController.isLoading.value &&
                    equipmentController.filteredList.isEmpty;
                if (loading) {
                  return Expanded(child: CommonStyles.shimmerWidget());
                }
                final rows = equipmentController.filteredList;
                final contractCentric =
                    equipmentController.isContractCentric;
                final Widget body;
                if (rows.isEmpty ||
                    equipmentController.errorMessage.isNotEmpty) {
                  body = CommonStyles.listingEmpty(
                    equipmentController.errorMessage.isNotEmpty
                        ? equipmentController.errorMessage.value
                        : 'No Equipment Assigned',
                  );
                } else if (contractCentric) {
                  body = ListView.builder(
                    padding: EdgeInsets.zero,
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    itemCount: rows.length,
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      final map = row is Map
                          ? Map<String, dynamic>.from(row)
                          : <String, dynamic>{};
                      return Padding(
                        padding: EdgeInsets.symmetric(
                            vertical: h * 0.006, horizontal: w * 0.01),
                        child: _contractEquipmentCard(map),
                      );
                    },
                  );
                } else {
                  final contracts = equipmentController.contracts;
                  body = ListView(
                    padding: EdgeInsets.zero,
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    children: [
                      if (contracts.isNotEmpty) ...[
                                   Padding(
                                     padding: EdgeInsets.fromLTRB(
                                         w * 0.01, 4, w * 0.01, 8),
                                     child: Text(
                                       'Contracts',
                                       style: GoogleFonts.roboto(
                                         fontWeight: FontWeight.w700,
                                         fontSize: 16,
                                         color: Colors.white,
                                       ),
                                     ),
                                   ),
                                   ...contracts.map((c) {
                                     final map = c is Map
                                         ? Map<String, dynamic>.from(c)
                                         : <String, dynamic>{};
                                     return Padding(
                                       padding: EdgeInsets.symmetric(
                                           vertical: h * 0.004,
                                           horizontal: w * 0.01),
                                       child: _contractCard(map),
                                     );
                                   }),
                                   Padding(
                                     padding: EdgeInsets.fromLTRB(
                                         w * 0.01, 12, w * 0.01, 8),
                                     child: Text(
                                       'Equipment',
                                       style: GoogleFonts.roboto(
                                         fontWeight: FontWeight.w700,
                                         fontSize: 16,
                                         color: Colors.white,
                                       ),
                                     ),
                                   ),
                                 ],
                                 ...List.generate(
                                   rows.length,
                                   (index) {
                                     final product = rows[index];
                                     return Padding(
                                       padding: EdgeInsets.symmetric(
                                           vertical: h * 0.006),
                                         child: Card(
                                         color: CommonStyles.listingFill,
                                         elevation: 0,
                                         shape: CommonStyles.listingCardShape(),
                                         child: Padding(
                                           padding: EdgeInsets.symmetric(
                                               horizontal: w * 0.03,
                                               vertical: h * 0.012),
                                           child: _customerEquipmentCard(
                                               product),
                                         ),
                                       ),
                                     );
                                   },
                                 ),
                               ],
                  );
                }
                return Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () =>
                        equipmentController.equipmentList(showLoader: false),
                    child: body,
                  ),
                );
              }),
            ],
          ),
        ),
    );
  }

  /// One card per API `data` row: nested equipment + contract fields.
  Widget _contractEquipmentCard(Map<String, dynamic> c) {
    final eq = c['equipment'] is Map
        ? Map<String, dynamic>.from(c['equipment'] as Map)
        : <String, dynamic>{};
    final endActive = _isCoverActive(c['EndDate']);
    final hasEnd = _hasCoverDate(c['EndDate']);
    final expired = hasEnd && !endActive;
    final active = endActive &&
        (c['is_active'] == true ||
            '${c['status_label'] ?? c['ContractStatus'] ?? ''}'
                .toLowerCase()
                .trim() ==
                'active');
    final label = !hasEnd
        ? 'Unknown'
        : expired
            ? 'Expired'
            : v(c['status_label'] ?? c['ContractStatus'] ?? 'Unknown');
    final title = v(eq['equipment'] ?? c['ContractCustomerName'] ?? 'Equipment');
    final equipmentPk = int.tryParse('${c['equipment_pk'] ?? eq['id'] ?? ''}');
    final equipmentPayload = <String, dynamic>{
      ...eq,
      if (equipmentPk != null) 'id': equipmentPk,
      'customerId': c['customer_id'],
      'bp_code': c['bp_code'] ?? eq['bp_code'],
    };

    // final pmMonths = [
    //   c['pm1_month'],
    //   c['pm2_month'],
    //   c['pm3_month'],
    //   c['pm4_month'],
    // ]
    //     .map((m) => '${m ?? ''}'.trim())
    //     .where((m) => m.isNotEmpty && m != '-' && m.toLowerCase() != 'na')
    //     .join(', ');

    return Card(
      color: CommonStyles.listingFill,
      elevation: 0,
      shape: CommonStyles.listingCardShape(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.roboto(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (v(eq['model']) != '--') v(eq['model']),
                          if (v(eq['serial_no']) != '--')
                            'S/N ${v(eq['serial_no'])}',
                        ].join(' · '),
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(right: 2, top: 2),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: expired
                        ? const Color(0xFF7F1D1D).withOpacity(0.55)
                        : active
                            ? const Color(0xFF166534).withOpacity(0.55)
                            : Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: expired
                          ? const Color(0xFFF87171)
                          : active
                              ? const Color(0xFF4ADE80)
                              : Colors.white54,
                    ),
                  ),
                  child: Text(
                    label.toUpperCase(),
                    style: GoogleFonts.roboto(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                PopupMenuButton<int>(
                  icon: const Icon(Icons.more_vert,
                      size: 22, color: Colors.white),
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 36, minHeight: 36),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  onSelected: (selected) {
                    if (equipmentPk == null) return;
                    switch (selected) {
                      case 2:
                        showBottomSheetWidget(
                          context,
                          ServiceHistoryWidget(
                            data: equipmentPayload,
                            customerId: equipmentPk,
                          ),
                        );
                        break;
                      case 3:
                        showBottomSheetWidget(
                          context,
                          ProductFeedBackwidget(data: equipmentPayload),
                        );
                        break;
                    }
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 2,
                      enabled: equipmentPk != null,
                      child: Text(
                        'Service History',
                        style: GoogleFonts.roboto(
                            fontWeight: FontWeight.w500, fontSize: 14),
                      ),
                    ),
                    PopupMenuItem(
                      value: 3,
                      enabled: equipmentPk != null,
                      child: Text(
                        'Product Feedback',
                        style: GoogleFonts.roboto(
                            fontWeight: FontWeight.w500, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            _detailRow('Equipment ID', v(eq['equipment_id'] ?? c['equipment_id'])),
            _detailRow('Principle', v(eq['equipment_principle'])),
            _detailRow('Installed', v(eq['Date_of_installation'])),
            _detailRow('AERB expiry', v(eq['aerb_expiry'] ?? eq['AERB_licenses_expiry'])),
            _detailRow('Location', [
              if (v(eq['city']) != '--') v(eq['city']),
              if (v(eq['Region']) != '--') v(eq['Region']),
            ].join(', ').replaceAll(RegExp(r'^,\s*|,\s*$'), '')),
            const SizedBox(height: 10),
            const Divider(color: Colors.white24, height: 1),
            const SizedBox(height: 10),
            Text(
              'Contract',
              style: GoogleFonts.roboto(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            _detailRow('ID', v(c['ContractID'])),
            _detailRow('Type', v(c['ContractType'])),
            _detailRow(
              'Period',
              '${v(c['StartDate'])} → ${v(c['EndDate'])}',
            ),
            // if (pmMonths.isNotEmpty)
            //   _detailRow('PMS', '${v(c['no_of_pms'])} · $pmMonths'),
            if ('${c['inclusions'] ?? ''}'.trim().isNotEmpty)
              _detailRow('Inclusions', v(c['inclusions'])),
            if ('${c['exclusions'] ?? ''}'.trim().isNotEmpty)
              _detailRow('Exclusions', v(c['exclusions'])),
          ],
        ),
      ),
    );
  }

  Widget _customerEquipmentCard(dynamic product) {
    final map = product is Map
        ? Map<String, dynamic>.from(product)
        : <String, dynamic>{};
    // Prefer API flags, but recompute from dates when format/status is wrong.
    final warrantyFromApi = map['warranty_status'] == 1;
    final contractFromApi =
        map['warranty_status'] == 0 && map['contract_status'] == 1;
    final warrantyActive = _isCoverActive(map['expiry_of_warranty']);
    final contractActive = _isCoverActive(map['contract_end_date']);
    final warranty = warrantyFromApi || warrantyActive;
    final contract = !warranty && (contractFromApi || contractActive);
    final coverLabel = warranty
        ? 'Under Warranty'
        : contract
            ? '${map['type_of_contract'] ?? 'Under Contract'}'
            : 'Out of cover';
    final region = map['equipment_zone'] ??
        map['Region'] ??
        map['region'] ??
        '--';

    String v(dynamic x) {
      if (x == null) return '--';
      final s = '$x'.trim();
      return s.isEmpty || s == 'null' ? '--' : s;
    }

    final rows = <(String, String)>[
      ('Model', v(map['model'])),
      ('Serial No', v(map['serial_no'])),
      ('Equipment Type', v(map['equipment_type'])),
      ('Installation Date', v(map['Date_of_installation'])),
      ('Ageing', v(map['Ageing'])),
      ('Region / Zone', v(region)),
      ('Total Warranty', v(map['total_warranty'])),
      ('Warranty Expiry', v(map['expiry_of_warranty'])),
      ('Contract Type', v(map['type_of_contract'])),
      ('Contract End Date', v(map['contract_end_date'])),
      ('Invoicing Frequency', v(map['invoicing_frequency'])),
      ('Spare Usage', v(map['spare_usage'])),
      ('AERB Licence Expiry', v(map['aerb_expiry'] ?? map['AERB_licenses_expiry'])),
      ('Equipment Status', v(map['equipment_status'] ?? map['status'])),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                v(map['equipment']),
                style: GoogleFonts.roboto(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.only(right: 4),
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white54),
              ),
              child: Text(
                coverLabel.toString().toUpperCase(),
                style: GoogleFonts.roboto(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            PopupMenuButton<int>(
              icon: const Icon(Icons.more_vert,
                  size: 22, color: Colors.white),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              onSelected: (selected) {
                switch (selected) {
                  case 2:
                    showBottomSheetWidget(
                      context,
                      ServiceHistoryWidget(
                        data: product,
                        customerId: product['id'],
                      ),
                    );
                    break;
                  case 3:
                    showBottomSheetWidget(
                      context,
                      ProductFeedBackwidget(data: product),
                    );
                    break;
                }
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 2,
                  child: Text(
                    'Service History',
                    style: GoogleFonts.roboto(
                        fontWeight: FontWeight.w500, fontSize: 14),
                  ),
                ),
                PopupMenuItem(
                  value: 3,
                  child: Text(
                    'Product Feedback',
                    style: GoogleFonts.roboto(
                        fontWeight: FontWeight.w500, fontSize: 14),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...rows.map((r) => _detailRow(r.$1, r.$2)),
        // Linked contracts for this equipment (active + expired)
        if (map['contracts'] is List && (map['contracts'] as List).isNotEmpty) ...[
          const SizedBox(height: 10),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 8),
          Text(
            'Contracts',
            style: GoogleFonts.roboto(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          ...(map['contracts'] as List).map((c) {
            final cm = c is Map
                ? Map<String, dynamic>.from(c)
                : <String, dynamic>{};
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _contractInline(cm),
            );
          }),
        ],
        Builder(builder: (_) {
          // Prefer real exclusions from first active (or any) contract
          String? exclusions;
          if (map['contracts'] is List) {
            for (final c in map['contracts'] as List) {
              if (c is! Map) continue;
              final ex = '${c['exclusions'] ?? ''}'.trim();
              if (ex.isNotEmpty && ex.toLowerCase() != 'na' && ex != '-') {
                exclusions = ex;
                if (c['is_active'] == true) break;
              }
            }
          }
          if (exclusions == null && !contract) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              const Divider(color: Colors.white24, height: 1),
              const SizedBox(height: 8),
              Text(
                'Service Exclusions',
                style: GoogleFonts.roboto(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                exclusions ??
                    '1. Spare parts cost is not included.\n2. Damage due to misuse is not covered.',
                style: GoogleFonts.roboto(
                  fontWeight: FontWeight.w400,
                  fontSize: 12,
                  color: Colors.white70,
                  height: 1.35,
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _contractCard(Map<String, dynamic> c) {
    final endActive = _isCoverActive(c['EndDate']);
    final hasEnd = _hasCoverDate(c['EndDate']);
    final expired = hasEnd && !endActive;
    final active = endActive &&
        (c['is_active'] == true ||
            '${c['status_label'] ?? c['ContractStatus'] ?? ''}'
                .toLowerCase()
                .trim() ==
                'active');
    final label = !hasEnd
        ? 'Unknown'
        : expired
            ? 'Expired'
            : v(c['status_label'] ?? c['ContractStatus'] ?? 'Unknown');
    final eq = c['equipment'] is Map
        ? Map<String, dynamic>.from(c['equipment'] as Map)
        : null;

    final pmMonths = [
      c['pm1_month'],
      c['pm2_month'],
      c['pm3_month'],
      c['pm4_month'],
    ]
        .map((m) => '${m ?? ''}'.trim())
        .where((m) => m.isNotEmpty && m != '-' && m.toLowerCase() != 'na')
        .join(', ');

    return Card(
      color: CommonStyles.listingFill,
      elevation: 0,
      shape: CommonStyles.listingCardShape(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    v(c['ContractID'] ?? c['sap_contract_no'] ?? 'Contract'),
                    style: GoogleFonts.roboto(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: expired
                        ? const Color(0xFF7F1D1D).withOpacity(0.55)
                        : active
                            ? const Color(0xFF166534).withOpacity(0.55)
                            : Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: expired
                          ? const Color(0xFFF87171)
                          : active
                              ? const Color(0xFF4ADE80)
                              : Colors.white54,
                    ),
                  ),
                  child: Text(
                    label.toUpperCase(),
                    style: GoogleFonts.roboto(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _detailRow('Customer', v(c['ContractCustomerName'])),
            _detailRow('BP Code', v(c['bp_code'])),
            _detailRow('Type', v(c['ContractType'])),
            _detailRow('Start', v(c['StartDate'])),
            _detailRow('End', v(c['EndDate'])),
            _detailRow('Warranty', v(c['total_warranty'])),
            _detailRow('Warranty Expiry', v(c['warranty_expiry'])),
            _detailRow('Equipment Status', v(c['equipment_status'])),
            _detailRow('PMS Count', v(c['no_of_pms'])),
            if (pmMonths.isNotEmpty) _detailRow('PMS Months', pmMonths),
            if ('${c['inclusions'] ?? ''}'.trim().isNotEmpty)
              _detailRow('Inclusions', v(c['inclusions'])),
            if ('${c['exclusions'] ?? ''}'.trim().isNotEmpty)
              _detailRow('Exclusions', v(c['exclusions'])),
            if (eq != null) ...[
              const SizedBox(height: 6),
              Text(
                'Contract equipment',
                style: GoogleFonts.roboto(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              _detailRow('Name', v(eq['equipment'])),
              _detailRow('Model', v(eq['model'])),
              _detailRow('Serial', v(eq['serial_no'])),
              _detailRow('Region', v(eq['Region'])),
            ],
          ],
        ),
      ),
    );
  }

  Widget _contractInline(Map<String, dynamic> c) {
    final endActive = _isCoverActive(c['EndDate']);
    final hasEnd = _hasCoverDate(c['EndDate']);
    final expired = hasEnd && !endActive;
    final active = endActive && c['is_active'] == true;
    final label = !hasEnd
        ? 'Unknown'
        : expired
            ? 'Expired'
            : v(c['status_label'] ?? c['ContractStatus'] ?? '—');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: CommonStyles.listingPanel(border: Colors.white24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${v(c['ContractType'])} · ${v(c['ContractID'])}',
                  style: GoogleFonts.roboto(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                label.toUpperCase(),
                style: GoogleFonts.roboto(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: expired
                      ? const Color(0xFFF87171)
                      : active
                          ? const Color(0xFF4ADE80)
                          : Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${v(c['StartDate'])} → ${v(c['EndDate'])}',
            style: GoogleFonts.roboto(fontSize: 11, color: Colors.white70),
          ),
          if ('${c['inclusions'] ?? ''}'.trim().isNotEmpty)
            Text(
              'Inclusions: ${v(c['inclusions'])}',
              style: GoogleFonts.roboto(fontSize: 11, color: Colors.white70),
            ),
          if ('${c['exclusions'] ?? ''}'.trim().isNotEmpty)
            Text(
              'Exclusions: ${v(c['exclusions'])}',
              style: GoogleFonts.roboto(fontSize: 11, color: Colors.white70),
            ),
        ],
      ),
    );
  }

  String v(dynamic x) {
    if (x == null) return '--';
    final s = '$x'.trim();
    return s.isEmpty || s == 'null' ? '--' : s;
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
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
            style: GoogleFonts.roboto(
              fontSize: 12,
              color: Colors.white54,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: GoogleFonts.roboto(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _hasCoverDate(dynamic raw) {
    if (raw == null) return false;
    final s = '$raw'.trim();
    return s.isNotEmpty && s != 'null' && s != '--' && s.toUpperCase() != 'NA';
  }

  /// True when cover date is today or in the future.
  bool _isCoverActive(dynamic raw) {
    if (!_hasCoverDate(raw)) return false;
    final s = '$raw'.trim();
    DateTime? dt = DateTime.tryParse(s);
    if (dt == null) {
      // m/d/y or m/d/Y
      final slash = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{2,4})$').firstMatch(s);
      if (slash != null) {
        var y = int.parse(slash.group(3)!);
        if (y < 100) y += 2000;
        dt = DateTime(y, int.parse(slash.group(1)!), int.parse(slash.group(2)!));
      }
    }
    if (dt == null) {
      // d-m-Y
      final dash = RegExp(r'^(\d{1,2})-(\d{1,2})-(\d{4})$').firstMatch(s);
      if (dash != null) {
        dt = DateTime(
          int.parse(dash.group(3)!),
          int.parse(dash.group(2)!),
          int.parse(dash.group(1)!),
        );
      }
    }
    if (dt == null) return false;
    final today = DateTime.now();
    final day = DateTime(dt.year, dt.month, dt.day);
    final now = DateTime(today.year, today.month, today.day);
    return !day.isBefore(now);
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/ui/widgets/richtext.dart';

import '../../ui/color/appColor.dart';
import '../../ui/hw_safe.dart';
import '../../ui/commonStatus.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/enginnerRichtext.dart';
import '../controller/equipment_controller.dart';
import 'package:get/get.dart';

import '../Screens/CustomerServiceDetailScreen.dart';

class ServiceHistoryWidget extends StatefulWidget {
  final int customerId;
  final dynamic data;

  const ServiceHistoryWidget({Key? key, this.data, required this.customerId}) : super(key: key);

  @override
  State<ServiceHistoryWidget> createState() => _ServiceHistoryWidgetState();
}
class _ServiceHistoryWidgetState extends State<ServiceHistoryWidget> {
  final EquipmentController equipmentController = Get.find<EquipmentController>(); // ✅ Use Get.find()

  void initState(){
     super.initState();
     _fetchData();
   }
  Future<void> _fetchData() async {
    await  equipmentController.Opportunitydetails(context,widget.customerId);

  }

  /// Normalises whatever the API returns for engineers into a list of
  /// {name, mobile} maps. Handles the new `engineers: [...]` array as well
  /// as the legacy single `engineer_name`/`engineer_mobile` fields.
  List<Map<String, dynamic>> _engineersOf(dynamic product) {
    final raw = product['engineers'];
    if (raw is List && raw.isNotEmpty) {
      return raw
          .whereType<Map>()
          .map((e) => {
                'name': e['engineer_name'] ?? e['name'] ?? '--',
                'mobile':
                    e['engineer_mobile'] ?? e['mobile'] ?? e['phone'] ?? '',
                'status': e['status'],
              })
          .toList();
    }
    final name = product['engineer_name'];
    if (name == null || '$name'.isEmpty) return const [];
    return [
      {
        'name': name,
        'mobile': product['engineer_mobile'] ?? '',
        'status': product['engineer_status'],
      },
    ];
  }

  Widget _engineerRow(Map<String, dynamic> e) {
    final mobile = '${e['mobile'] ?? ''}'.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.person_outline,
              size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${e['name'] ?? '--'}',
                  style: GoogleFonts.roboto(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                if (mobile.isNotEmpty)
                  Text(
                    '+91 $mobile',
                    style: GoogleFonts.roboto(
                      fontSize: 11,
                      color: Colors.grey.shade700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openDetails(dynamic product) {
    final data = Map<String, dynamic>.from(product as Map);
    data['serviceRequestId'] ??= data['id'];
    Get.to(() => CustomerServiceDetailScreen(data: data));
  }

  @override
  Widget build(BuildContext context) {

    final width = MediaQuery
        .of(context)
        .size
        .width;
    final height = MediaQuery
        .of(context)
        .size
        .height;
    return HwSafeBottom(
      child: Container(
      width: width,
      height: height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(22),
        ),
      ),
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => equipmentController.Opportunitydetails(
              context,
              widget.customerId,
              showLoader: false,
            ),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Center(
                      child: Container(
                        height: 3,
                        width: 80,
                        decoration: BoxDecoration(
                          color: Colors.grey,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11.0),
                      child: Center(

                        child: Text(
                          "Service History",
                          style: GoogleFonts.roboto(
                            fontSize: 17,
                            color: Colors.black,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),

                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment
                          .spaceBetween,
                      children: [
                        Text(
                          'Equipment Name',style: CommonStyles.requestTextStyle(),),
                        Text((widget.data['equipment'] ??
                            '- -')
                            .toString() ??
                            '- -'),
                      ],
                    ),
                    SizedBox(height: height*0.009),

                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment
                          .spaceBetween,
                      children: [
                        Text(
                          'Service Number',style: CommonStyles.requestTextStyle(),),
                        Text((widget.data['serial_no'] ??
                            '- -')),
                      ],
                    ),
                    SizedBox(height: height*0.009),

                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment
                          .spaceBetween,
                      children: [
                        Text(
                          'Purchased Date',style: CommonStyles.requestTextStyle(),),
                        Text((widget.data['Date_of_installation']??
                            '- -')),
                      ],
                    ),
                    SizedBox(height: height * 0.009),

    Obx(() {
      return equipmentController.isLoading2.value == true
          ? SizedBox(
        height: height * 0.3,
          child: CommonStyles.shimmerWidget()
      )
          : SizedBox(
        height: height * 0.5,
          child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Obx(() {
                print("equipmentController.oppdetails.value");
                print('');


                print(equipmentController.oppdetails.value);
                return
                  (equipmentController.oppdetails.isEmpty ||
                    equipmentController.errorMessage2.isNotEmpty) ?
                Center(
                  child: Text((equipmentController.errorMessage2.isEmpty) ?
                  'No Services Found' : 'Something Went Wrong',
                    style: TextStyle(fontSize: 18),
                  ),

                ) :

                ListView.builder(
                  // controller: _scrollController,
                    itemCount: equipmentController.oppdetails.length,
                    //+ (equipmentController.isLoadingMore.value ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index ==
                          equipmentController
                              .oppdetails.length) {
                        return Center(
                            child: CircularProgressIndicator());
                      }

                      final product = equipmentController.oppdetails[index];
                      int status = product['service_status'];
                      final engineers = _engineersOf(product);
                      return Padding(
                        padding: EdgeInsets.symmetric(
                            vertical: height * 0.008),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    getServiceText(product['service_type']),
                                    style: GoogleFonts.roboto(
                                      fontSize: 17,
                                      color: Colors.black,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    getStatusText(status, null),
                                    style: CommonStyles.requestTextStyle(
                                      color: getStatusColor(status),
                                    ),
                                  ),
                                ],
                              ),
                              EngneerCommonRichText(
                                  label: 'Service Code: ',
                                  value: (product['service_no_prefix'] ?? '--')),
                              EngneerCommonRichText(
                                  label: 'Service Date: ',
                                  value: (product['service_date'] ?? '--')),

                              // ── Engineers (single or multiple) ──
                              Padding(
                                padding:
                                    const EdgeInsets.only(top: 6, bottom: 2),
                                child: Text(
                                  engineers.length > 1
                                      ? 'Engineers'
                                      : 'Engineer',
                                  style: GoogleFonts.roboto(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ),
                              if (engineers.isEmpty)
                                Text(
                                  '--',
                                  style: GoogleFonts.roboto(
                                      fontSize: 13,
                                      color: Colors.black87),
                                )
                              else
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: engineers
                                      .map((e) => _engineerRow(e))
                                      .toList(),
                                ),

                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => _openDetails(product),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                  ),
                                  icon: const Icon(Icons.arrow_forward,
                                      size: 16),
                                  label: Text(
                                    'View Details',
                                    style: GoogleFonts.roboto(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    });

              })
          )
      );
    })
   ] )
    )
    )
    )
    ),
    );
    }
}
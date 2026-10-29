import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/equipmentWidget/ViewRequest.dart';

import '../../core/logindetail.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/CommonBackground.dart';
import '../../ui/MilestoneScreen.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/headers.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/enginnerRichtext.dart';
import '../../ui/widgets/richtext.dart';
import '../Engcontroller/enginnerService_controller.dart';
import 'package:get/get.dart';

import '../EngineerWidget/EngineerView.dart';
import '../EngineerWidget/spareRequest.dart';

class Enginnerservicescreen extends StatefulWidget {
  const Enginnerservicescreen({super.key});

  @override
  State<Enginnerservicescreen> createState() => _ServicescreenState();
}

class _ServicescreenState extends State<Enginnerservicescreen> {

  EnginnerserviceController serviceController = Get.put(EnginnerserviceController());

  // Local search + extra status filter applied on top of the controller's
  // open/closed chip filter.
  String _query = '';
  int? _statusFilter; // null = all matching, else specific service_status
  final TextEditingController _searchController = TextEditingController();

  static const Map<int, String> _statusOptions = {
    0: 'Pending',
    1: 'Assigned',
    2: 'Approved',
    3: 'Rejected',
    4: 'En route',
    5: 'In Progress',
    6: 'Part Await',
    9: 'Closed',
    10: 'Mgr Close',
    11: 'On Hold',
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void showBottomSheetWidget(BuildContext context, Widget childWidget) {
    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: childWidget,
      ),
    );
  }

  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    final user = await LoginHelper.getUser();
    userid = user['id'];
  }

  int? userid;
  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      body: CommonBackground(
        //  padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              // SizedBox(
              //   height: height * 0.019,
              // ),
            //  CommonHeader(Colors.white),
              // SizedBox(
              //   height: height * 0.012,
              // ),
              // Row(
              //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //   children: [
              //     Text(
              //       "Service Request",
              //       style: GoogleFonts.roboto(
              //           fontWeight: FontWeight.w700, fontSize: 18),
              //     ),
              //
              //   ],
              // ),
              SizedBox(height: height * 0.015),
              // ---- Search + status filter row ----
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search,
                              size: 18, color: Colors.grey.shade600),
                          const SizedBox(width: 6),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (v) =>
                                  setState(() => _query = v.trim()),
                              style: GoogleFonts.roboto(fontSize: 13),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                isCollapsed: true,
                                hintText: 'Search',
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
                                  size: 16, color: Colors.grey.shade600),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int?>(
                        value: _statusFilter,
                        hint: Text('Status',
                            style: GoogleFonts.roboto(
                                fontSize: 13, color: Colors.grey.shade700)),
                        style: GoogleFonts.roboto(
                            fontSize: 13, color: Colors.black87),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('All'),
                          ),
                          ..._statusOptions.entries.map(
                            (e) => DropdownMenuItem<int?>(
                              value: e.key,
                              child: Text(e.value),
                            ),
                          ),
                        ],
                        onChanged: (v) => setState(() => _statusFilter = v),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: height * 0.012),
              // Obx(() => Row(
              //   children: [
              //     GestureDetector(
              //       onTap: () {
              //         serviceController.searchServicesStatus(1);
              //       },
              //       child: Container(
              //         height: 35,
              //         margin: EdgeInsets.only(right: 10),
              //         decoration: BoxDecoration(
              //           color: serviceController.selectedStatus.value == 1
              //               ? Colors.red
              //               : Colors.white,
              //           borderRadius: BorderRadius.circular(30),
              //           border: Border.all(color: Colors.grey.shade300),
              //         ),
              //         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              //         child: Text(
              //           'Open Services',
              //           style: GoogleFonts.roboto(
              //             fontSize: 15,
              //             fontWeight: FontWeight.w400,
              //             color: serviceController.selectedStatus.value == 1
              //                 ? Colors.white
              //                 : Colors.black,
              //           ),
              //         ),
              //       ),
              //     ),
              //     GestureDetector(
              //       onTap: () {
              //         serviceController.searchServicesStatus(9);
              //       },
              //       child: Container(
              //         height: 35,
              //         margin: EdgeInsets.only(right: 0),
              //         decoration: BoxDecoration(
              //           color: serviceController.selectedStatus.value == 9
              //               ? Colors.red
              //               : Colors.white,
              //           borderRadius: BorderRadius.circular(30),
              //           border: Border.all(color: Colors.grey.shade300),
              //         ),
              //         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              //         child: Text(
              //           'Closed Services',
              //           style: GoogleFonts.roboto(
              //             fontSize: 15,
              //             fontWeight: FontWeight.w400,
              //             color: serviceController.selectedStatus.value == 9
              //                 ? Colors.white
              //                 : Colors.black,
              //           ),
              //         ),
              //       ),
              //     ),
              //   ],
              // )),


              SizedBox(height: height * 0.015),
              Obx(() {
                return serviceController.isLoading.value == true
                    ? SizedBox(
                        height: height * 0.3, child: CommonStyles.shimmerWidget())
                    : Expanded(
                        child: Padding(
                            padding: const EdgeInsets.all(0.0),
                            child: Obx(() {
                              final q = _query.toLowerCase();
                              final visible = serviceController.filteredList
                                  .where((p) {
                                if (_statusFilter != null &&
                                    p['service_status'] != _statusFilter) {
                                  return false;
                                }
                                if (q.isEmpty) return true;
                                final hay = ('${p['equipment_name'] ?? ''} '
                                        '${p['service_no_prefix'] ?? ''} '
                                        '${p['request_by'] ?? ''} '
                                        '${p['request_mobile'] ?? ''} '
                                        '${p['remarks'] ?? ''}')
                                    .toLowerCase();
                                return hay.contains(q);
                              }).toList();

                              return (visible.isEmpty ||
                                      serviceController.errorMessage.isNotEmpty)
                                  ? Center(
                                      child: Text(
                                        (visible.isEmpty)
                                            ? 'No Services Found'
                                            : 'Something Went Wrong',
                                        style: TextStyle(fontSize: 18,color: Colors.grey.shade300),
                                      ),
                                    )
                                  : ListView.builder(
                                      // controller: _scrollController,
                                      itemCount: visible.length,
                                      //+ (equipmentController.isLoadingMore.value ? 1 : 0),
                                      itemBuilder: (context, index) {
                                        if (index == visible.length) {
                                          return Center(
                                              child: CircularProgressIndicator());
                                        }

                                        final product = visible[index];
                                        int status = product['service_status'];

                                        final matchedEngineer = product['engineers']
                                            .firstWhere((engineer) => engineer['id'] == userid, orElse: () => null);

                                        int? engineerStatus = matchedEngineer?['service_status'];

                                        return GestureDetector(
                                          child: Card(
                                            elevation: 0.5,
                                            color: Colors.black12, // frosted effect

                                            child: Container(
                                                // width: w,
                                                // height: h * 0.7,
                                                // decoration: const BoxDecoration(
                                                //   color: Colors.white,
                                                //   borderRadius: BorderRadius.only(
                                                //     topLeft: Radius.circular(22),
                                                //     topRight: Radius.circular(22),
                                                //   ),
                                                // ),
                                                child: Padding(
                                                    padding: EdgeInsets.symmetric(
                                                        horizontal: width * 0.02,
                                                        vertical: height * 0.001),
                                                    child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Row(
                                                            // mainAxisAlignment:
                                                            // MainAxisAlignment
                                                            //     .spaceBetween,
                                                            children: [
                                                              Text(
                                                                product[
                                                                    'equipment_name'] ?? '--',
                                                                style: GoogleFonts
                                                                    .roboto(
                                                                  fontSize: 15,
                                                                  color:
                                                                      Colors.white,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                ),
                                                              ),
                                                              SizedBox(
                                                                width: 10,
                                                              ),

                                                           if([0,3].contains(engineerStatus))
                                                                  Text(engineerStatus == 0 ? 'Pending':'Rejected',
                                                              style: CommonStyles
                                                                  .requestTextStyle(
                                                                color:
                                                              (engineerStatus == 0) ? Colors.yellow:Colors.red),
                                                              ),

                                                              // if(engineerStatus == 2)

                                                              Text(
                                                                getStatusText(
                                                                    status,null),
                                                                style: CommonStyles
                                                                    .requestTextStyle(
                                                                  color:
                                                                  getStatusColor(
                                                                      status),
                                                                ),
                                                              ),

                                                              Spacer(),
                                                              PopupMenuButton<int>(
                                                                color: Colors.white,
                                                                icon: Icon(Icons
                                                                    .more_horiz_outlined,size: 25,color: Colors.white,),
                                                                onSelected:
                                                                    (value) {
                                                                  switch (value) {
                                                                    case 1:
                                                                      Navigator.push(
                                                                        context,
                                                                        MaterialPageRoute(
                                                                          builder: (_) => EngineerViewRequest(
                                                                            data: product,
                                                                            engineerStatus: engineerStatus ?? 0,
                                                                            custid: userid ?? 0,
                                                                          ),
                                                                        ),
                                                                      );
                                                                      print(
                                                                          "Option 1 Clicked");
                                                                      break;
                                                                    case 2:

                                                                       showBottomSheetWidget(context, SpareRequest(serviceId:product['serviceRequestId'],data: product,));

                                                                      print(
                                                                          "Option 2 Clicked");
                                                                      break;
                                                                    case 3:
                                                                      Navigator.push(
                                                                        context,
                                                                        MaterialPageRoute(
                                                                          builder: (_) => EngineerViewRequest(
                                                                            data: product,
                                                                            close: true,
                                                                            engineerStatus: engineerStatus ?? 0,
                                                                            custid: userid ?? 0,
                                                                          ),
                                                                        ),
                                                                      );
                                                                      // showBottomSheetWidget(context, ServiceHistoryWidget());
                                                                      print(
                                                                          "Option 3 Clicked");
                                                                      break;
                                                                    case 5:
                                                                      final id = product['serviceRequestId'] ?? product['id'];
                                                                      final sid = id is int ? id : int.tryParse('${id ?? ''}');
                                                                      if (sid == null) {
                                                                        break;
                                                                      }
                                                                      Get.to(() => MilestoneScreen(
                                                                            serviceCode: '${product['service_no_prefix'] ?? '--'}',
                                                                            actions: serviceController.serviceActions,
                                                                            loading: serviceController.isLoadingActions,
                                                                            onLoad: () => serviceController.fetchServiceActions(context, sid),
                                                                          ));
                                                                      break;

                                                                  }
                                                                },
                                                                itemBuilder:
                                                                    (context) => [
                                                                  PopupMenuItem(
                                                                    value: 1,
                                                                    child: Text(
                                                                      "View",
                                                                      style: GoogleFonts.roboto(
                                                                          fontWeight:
                                                                              FontWeight
                                                                                  .w500,
                                                                          fontSize:
                                                                              15),
                                                                    ),
                                                                  ),
                                                                  // if (product['service_status'] == 1)
                                                                     if (![3, 1,9,2].contains(product['service_status']))
                                                                       PopupMenuItem(
                                                                        value: 2,
                                                                        child: Text(
                                                                          "Spare Request",
                                                                          style: GoogleFonts.roboto(
                                                                              fontWeight: FontWeight
                                                                                  .w500,
                                                                              fontSize:
                                                                                  15),
                                                                        ),
                                                                      ),
                                                                  if (product['service_status'] != 9 && product['service_status'] == 11)
                                                                    PopupMenuItem(
                                                                      value: 3,
                                                                      child: Text(
                                                                        "Close Request",
                                                                        style: GoogleFonts.roboto(
                                                                            fontWeight:
                                                                                FontWeight
                                                                                    .w500,
                                                                            fontSize:
                                                                                15),
                                                                      ),
                                                                    ),
                                                                  PopupMenuItem(
                                                                    value: 5,
                                                                    child: Text(
                                                                      "Milestone",
                                                                      style: GoogleFonts.roboto(
                                                                        fontWeight: FontWeight.w500,
                                                                        fontSize: 15,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                      // PopupMenuItem(
                                                                      //   value: 4,
                                                                      //   child: Text(
                                                                      //     "En route",
                                                                      //     style: GoogleFonts.roboto(
                                                                      //         fontWeight:
                                                                      //         FontWeight
                                                                      //             .w500,
                                                                      //         fontSize:
                                                                      //         15),
                                                                      //   ),
                                                                      // ),
                                                                ],
                                                              )
                                                            ],
                                                          ),
                                                          Padding(
                                                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                            child: CommonRichText(
                                                              label:
                                                              'Service Code:',
                                                              value:
                                                              "${product['service_no_prefix'] ?? '--'}",
                                                            ),
                                                          ),
                                                          Padding(
                                                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                            child: CommonRichText(
                                                              label: 'Service Date: ',
                                                              value: (product[
                                                                      'service_date'] ??
                                                                  '--'),
                                                            ),
                                                          ),
                                                          Padding(
                                                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                            child: CommonRichText(
                                                                label: 'Client:',
                                                                value: product[
                                                                        'request_by'] ??
                                                                    '--'),
                                                          ),
                                                          Padding(
                                                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                            child: CommonRichText(
                                                                label: 'PH: 91+',
                                                                value: product[
                                                                        'request_mobile'] ??
                                                                    '00000XX000'),
                                                          ),
                                                          Padding(
                                                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                            child: CommonRichText(
                                                                label: 'Issue: ',
                                                                value: product[
                                                                        'remarks'] ??
                                                                    '--'),
                                                          ),

                                                          // Equipment Name

                                                          // Pending
                                                          // Service Date: 25/01/2025remarks
                                                          // Engineer: Krishnaservice_date
                                                          // PH: +91 9876543210
                                                          Align(
                                                            alignment: Alignment
                                                                .bottomRight,
                                                            child: Text(
                                                              getServiceText(product[
                                                              'service_type']),
                                                              style: CommonStyles
                                                                  .requestTextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  weight:
                                                                  FontWeight
                                                                      .w500),
                                                            ),
                                                          ),
                                                        ]

                                                    ))),
                                          ),
                                        );
                                      });
                            })));
              })
            ],
          ),
        ),
      ),
    );
  }
}

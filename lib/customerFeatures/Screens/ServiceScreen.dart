import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/controller/service_controller.dart';
import 'package:healthware/customerFeatures/equipmentWidget/ViewRequest.dart';
import 'package:healthware/customerFeatures/Screens/CustomerServiceDetailScreen.dart';

import '../../Login/login_controller.dart';
import '../../ui/CommonBackground.dart';
import '../../ui/MilestoneScreen.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/headers.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/richtext.dart';
import 'package:get/get.dart';

import '../equipmentWidget/NewServiceRequestWidget.dart';
import '../equipmentWidget/ProductWidget.dart';
import '../equipmentWidget/ServiceRequest.dart';
import '../equipmentWidget/feedback.dart';

class Servicescreen extends StatefulWidget {
  const Servicescreen({super.key});

  @override
  State<Servicescreen> createState() => _ServicescreenState();
}

class _ServicescreenState extends State<Servicescreen> {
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
   await serviceController.serviceList(context);
  }

  ServiceController serviceController = Get.put(ServiceController());
  LoginController loginController = Get.put(LoginController());
bool call = false;
  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      body: CommonBackground(
        //  padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              // SizedBox(
              //   height: h * 0.01,
              // ),

              Obx(() {
                return serviceController.isLoading.value == true
                    ? Expanded(child: CommonStyles.shimmerWidget())
                    : Expanded(
                        child: Padding(
                            padding: const EdgeInsets.all(0.0),
                            child: Obx(() {
                              return (serviceController.filteredList.isEmpty ||
                                      serviceController.errorMessage.isNotEmpty)
                                  ? Center(
                                      child: Container(
                                       padding: EdgeInsets.all(12),
                                        color: Colors.white,
                                        child: Text(
                                          //(serviceController.errorMessage.isNotEmpty)?
                                          'No Services Found',
                                          //:'Something Went Wrong',
                                          style: TextStyle(fontSize: 18),
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      // controller: _scrollController,
                                      itemCount:
                                          serviceController.filteredList.length,
                                      //+ (equipmentController.isLoadingMore.value ? 1 : 0),
                                      itemBuilder: (context, index) {
                                        if (index ==
                                            serviceController
                                                .filteredList.length) {
                                          return Center(
                                              child: CircularProgressIndicator());
                                        }

                                        final product =
                                            serviceController.filteredList[index];
                                        int status = product['service_status'];
                                        if (![0, 1, 3].contains(status)) {
                                            call == true;
                                        }
                                        return Padding(
                                            padding: EdgeInsets.symmetric(
                                                vertical: h * 0.002
                                            ),
                                            child: Card(
                                              elevation: 0.5,
                                            color: Colors.black12, // frosted effect

                                              shape:  RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(12.0),
                                        side: BorderSide(color: Colors.white, width: 1), // white border

                                        ),


                                              // width: w,
                                              // height: h * 0.7,
                                            //   decoration: BoxDecoration(
                                            // color: Colors.white,
                                            //   borderRadius: BorderRadius.all(Radius.circular(22),
                                            //
                                            //   ),
                                            //     border: Border.all(
                                            //       color: Colors.red.shade200,
                                            //       width: 2
                                            //       // Change this to any color you want
                                            //       //  width: 0.5, // Adjust border width if needed
                                            //     ),
                                            //   ),

                                              child: Padding(
                                                padding: EdgeInsets.symmetric(
                                                    horizontal: w * 0.02,
                                                    vertical: h * 0.01
                                                ),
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
                                                              'equipment'],
                                                          style: GoogleFonts
                                                              .roboto(
                                                            fontSize: 16,
                                                            color: Colors.white,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700,
                                                          ),
                                                        ),
                                                        SizedBox(
                                                          width: 10,
                                                        ),
                                                        // Text((product['service_status'] == 0)
                                                        //     ? 'pending'
                                                        //     : (product['service_status'] == 1)
                                                        //     ? "Approved"
                                                        //     : (product['service_status'] == 2) ? "Hold" : "Closed",
                                                        //
                                                        //     style: CommonStyles
                                                        //         .requestTextStyle(
                                                        //         color: (product['service_status'] == 0)
                                                        //             ? Color(0xFFCC934C)
                                                        //             : (product['service_status'] == 1)
                                                        //             ? Color(0xFF17B54C)
                                                        //             : (product['service_status'] == 2)
                                                        //             ? Color(0xFFFA5C52)
                                                        //             : AppColors.primary
                                                        //     )
                                                        // ),
                                                        Text(
                                                          getStatusText(
                                                              status),
                                                          style: CommonStyles
                                                              .requestTextStyle(
                                                            color:
                                                                getStatusColor(
                                                                    status)
                                                          ),
                                                        ),

                                                        Spacer(),
                                                        SizedBox(
                                                          height: 20,
                                                          child: PopupMenuButton<int>(
                                                            color: Colors.white,
                                                            icon: Icon(Icons.more_horiz_outlined,size: 25, color: Colors.white,),
                                                            // Three-dot menu icon
                                                            onSelected:
                                                                (value) {
                                                              switch (value) {

                                                                case 1:
                                                                  Get.to(
                                                                    () => CustomerServiceDetailScreen(
                                                                      data: Map<String,
                                                                              dynamic>.from(
                                                                          product),
                                                                    ),
                                                                  );
                                                                  print(
                                                                      "Option 1 Clicked");
                                                                  break;
                                                                case 2:
                                                                  showBottomSheetWidget(
                                                                      context,
                                                                      ServiceRequestWidget(
                                                                        data:
                                                                            product,
                                                                        fromEquipment:
                                                                            false,
                                                                        editService:
                                                                            true,
                                                                      ));

                                                                  print(
                                                                      "Option 2 Clicked");
                                                                  break;
                                                                case 3:
                                                                  showBottomSheetWidget(
                                                                      context,
                                                                      ViewRequest(
                                                                        data:
                                                                            product,
                                                                        hold:
                                                                            true,
                                                                      ));
                                                                  print(
                                                                      "Option 3 Clicked");
                                                                  break;
                                                                case 4:
                                                                  showBottomSheetWidget(
                                                                    context,

                                                                    FeedbackSurvey(
                                                                        data:
                                                                            product),
                                                                    //   (data: product,close: true,)
                                                                  );
                                                                  print(
                                                                      "Option 4 Clicked");
                                                                  break;
                                                                case 5:
                                                                  final id = product[
                                                                          'serviceRequestId'] ??
                                                                      product['id'];
                                                                  final sid = id is int
                                                                      ? id
                                                                      : int.tryParse(
                                                                          '${id ?? ''}');
                                                                  if (sid ==
                                                                      null) {
                                                                    break;
                                                                  }
                                                                  Get.to(() =>
                                                                      MilestoneScreen(
                                                                        serviceCode:
                                                                            '${product['service_no_prefix'] ?? '--'}',
                                                                        actions: serviceController
                                                                            .serviceActions,
                                                                        loading: serviceController
                                                                            .isLoadingActions,
                                                                        onLoad: () =>
                                                                            serviceController
                                                                                .fetchServiceActions(
                                                                                    context,
                                                                                    sid),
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
                                                                          15, color: Colors.black,),
                                                                ),
                                                              ),
                                                              // if (status != 9)
                                                              //   PopupMenuItem(
                                                              //     value: 2,
                                                              //     child: Text(
                                                              //       "Edit Request",
                                                              //       style: GoogleFonts.roboto(
                                                              //           fontWeight:
                                                              //               FontWeight
                                                              //                   .w500,
                                                              //           fontSize:
                                                              //               14, color: Colors.black,),
                                                              //     ),
                                                              //   ),
                                                              //   if(![3, 2].contains(status) && status != 3)

                                                              //   PopupMenuItem(
                                                              //   value: 3,
                                                              //   child: Text("Hold Request", style: GoogleFonts.roboto(
                                                              //       fontWeight: FontWeight.w500, fontSize: 15),),
                                                              // ),
                                                              if (status == 9)
                                                                PopupMenuItem(
                                                                  value: 4,
                                                                  child: Text(
                                                                    "FeedBack",
                                                                    style: GoogleFonts.roboto(
                                                                        fontWeight:
                                                                            FontWeight
                                                                                .w500,
                                                                        fontSize:
                                                                            14, color: Colors.black,),
                                                                  ),
                                                                ),
                                                              PopupMenuItem(
                                                                value: 5,
                                                                child: Text(
                                                                  "Milestone",
                                                                  style: GoogleFonts.roboto(
                                                                    fontWeight: FontWeight.w500,
                                                                    fontSize: 14,
                                                                    color: Colors.black,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        )
                                                      ],
                                                    ),
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                      child: CommonRichText(
                                                        label:
                                                        'Service Code:',
                                                        value:
                                                        "${product['service_no_prefix'] ?? '--'}",
                                                      ),
                                                    ),
                                                    if (status != 3)
                                                      Column(
                                                        children: [
                                                          Padding(
                                                            padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                            child: CommonRichText(
                                                              label:
                                                                  'Service Date:',
                                                              value:
                                                                  "${product['service_date'] ?? '--'}",
                                                            ),
                                                          ),
                                                          Padding(
                                                            padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                            child: CommonRichText(
                                                              label:
                                                              'Priority:',
                                                              value:
                                                              "${product['priority'] ?? '--'}",
                                                            ),
                                                          ),
                                                        ],
                                                      ),

                                                    if (product[
                                                            'request_by'] !=
                                                        null) ...[
                                                      Padding(
                                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                        child: CommonRichText(
                                                            label:
                                                                'Request By:   ',
                                                            value: product[
                                                                    'request_by'] ??
                                                                '--'),
                                                      ),
                                                      Padding(
                                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                        child: CommonRichText(
                                                            label:
                                                                'Request PH:  ',
                                                            value: "${product[
                                                                       'request_mobile'] ??
                                                                          '00000XX000'}"),
                                                      ),

                                                      // Text("Purchased Date: @5/01/2025",
                                                      //   style: GoogleFonts.roboto(fontWeight: FontWeight.w400),)
                                                    ],
                                                    if (![3, 2, 1, 0
                                                    ].contains(status)) ...[
                                                      Padding(
                                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                        child: CommonRichText(
                                                            label:
                                                                'Engineer:       ',
                                                            value: product[
                                                                    'engineer_name'] ??
                                                                '--'),
                                                      ),
                                                      Padding(
                                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                        child: CommonRichText(
                                                            label:
                                                                'Engineer PH: ',
                                                            value: "${
                                                              product['engineer_mobile'] ??
                                                                  '00000XX000'
                                                            }"),
                                                      ),

                                                      // Text("Purchased Date: @5/01/2025",
                                                      //   style: GoogleFonts.roboto(fontWeight: FontWeight.w400),)
                                                    ],
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                      child: CommonRichText(
                                                        label: 'Issue:             ',
                                                        value: product['fault_category'] != null
                                                            ? "${product['fault_category']} - ${product['fault_category_others'] ?? ''}"
                                                            : (product['remarks'] ?? '--'),
                                                      ),
                                                    ),
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                      child: CommonRichText(
                                                        label:
                                                        'Requested At:',
                                                        value:
                                                        "${product['createdAt'] ?? '--'}",
                                                      ),
                                                    ),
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
                                                                        .w400),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ));
                                      });
                            })));
              })
            ],
          ),
        ),
      ),
    );
  }

  String getServiceText(int status) {
    switch (status) {
      case 1:
        return "Service";
      case 2:
        return "PMS";
      case 3: //Reject
        return "Enquiry";
      default:
        return "unk";
    }
  }

  String getStatusText(int status) {
    switch (status) {
      case 0:
        return "Pending";
      case 1:
        return "Pending";
      case 2:
        return "Approved";
      case 3: //Reject
        return "Pending";
      case 4:
        return "En route";
      case 5:
        return "In Progress";
      case 6:
        return "Part Await";
      case 7:
        return "Part Approval";
      case 8:
        return "Part Reject";
      case 9:
        return "Closed";
      case 10:
        return "Waiting to close Service";
      default:
        return "issue";
    }
  }

  Color getStatusColor(int status) {
    switch (status) {
      case 0:
        return Color(0xFFCC934C); // Pending
      case 1:
        return Color(0xFFCC934C); // Assigned
      case 2:
        return Color(0xFF17B54C); // Approved
      case 3:
        return Color(0xFFCC934C); // Reject
      case 4:
        return Color(0xFFCC934C); // Enroute
      case 5:
        return Color(0xFF17B54C); // In Progress
      case 6:
        return Color(0xFFFA5C52); // Part Request/Await
      case 7:
        return Color(0xFF17B54C); // Part Approval
      case 8:
        return Color(0xFFFA5C52); // Part Reject
      case 9:
        return AppColors.primary;
      case 10:
        return AppColors.primary; // Closed
      default:
        return Colors.grey;
    }
  }
}

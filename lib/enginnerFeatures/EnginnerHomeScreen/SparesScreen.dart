import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../ui/CommonBackground.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/headers.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/enginnerRichtext.dart';
import '../../ui/widgets/richtext.dart';
import '../Engcontroller/enginnerService_controller.dart';
import 'package:get/get.dart';

import '../EngineerWidget/spareRequest.dart';

class SparesScreen extends StatefulWidget {
  const SparesScreen({super.key});

  @override
  State<SparesScreen> createState() => _SparesScreenState();
}

class _SparesScreenState extends State<SparesScreen> {
  EnginnerSpareController spareController = Get.put(EnginnerSpareController());
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    await spareController.RequestedSpares(context,null);
  }

  Future<void> _launchURL(url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception("Could not launch $url");
    }
  }
  bool showImages = false;
  int? isExpanded;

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
              // Obx(() => Row(
              //   children: [
              //     GestureDetector(
              //       onTap: () {
              //         spareController.searchServicesStatus(1);
              //       },
              //       child: Container(
              //         height: 35,
              //         margin: EdgeInsets.only(right: 10),
              //         decoration: BoxDecoration(
              //           color: spareController.selectedStatus.value == 1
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
              //             color: spareController.selectedStatus.value == 1
              //                 ? Colors.white
              //                 : Colors.black,
              //           ),
              //         ),
              //       ),
              //     ),
              //     GestureDetector(
              //       onTap: () {
              //         spareController.searchServicesStatus(9);
              //       },
              //       child: Container(
              //         height: 35,
              //         margin: EdgeInsets.only(right: 0),
              //         decoration: BoxDecoration(
              //           color: spareController.selectedStatus.value == 9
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
              //             color: spareController.selectedStatus.value == 9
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
                return spareController.isLoading.value == true
                    ? SizedBox(
                    height: height * 0.3, child: CommonStyles.shimmerWidget())
                    : Expanded(
                    child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: Obx(() {
                          return (spareController.filteredList.isEmpty ||
                              spareController.errorMessage.isNotEmpty)
                              ? Center(
                            child: Text(
                              (spareController.filteredList.isEmpty)
                                  ? 'No Services Found'
                                  : 'Something Went Wrong',
                              style: TextStyle(fontSize: 18,color: Colors.grey.shade300),
                            ),
                          )
                              : ListView.builder(
                            // controller: _scrollController,
                            shrinkWrap: true,
                              physics: NeverScrollableScrollPhysics(),
                              itemCount:
                              spareController.filteredList.length,
                              //+ (equipmentController.isLoadingMore.value ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index ==
                                    spareController.filteredList.length) {
                                  return Center(
                                      child: CircularProgressIndicator());
                                }

                                final product =
                                spareController.filteredList[index];
                                int status = product['status'];
                                List<String> imageList = [];
                                if (product["image"] != null &&
                                    product["image"].toString() != "") {
                                  try {
                                    imageList = List<String>.from(
                                        json.decode(product["image"]));
                                  } catch (e) {
                                    print(
                                        "Failed to decode image list: $e");
                                    imageList = [];
                                  }
                                }
                                return GestureDetector(
                                   onTap: () {
                                      setState(() {
                                        if (isExpanded == index) {
                                          isExpanded =
                                          null; // collapse if already expanded
                                        } else {
                                          isExpanded =
                                              index; // expand tapped one
                                        }
                                      });
                                    },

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
                                                vertical: height * 0.01),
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
                                                      // Text(
                                                      //   product[
                                                      //   'equipment'],
                                                      //   style: GoogleFonts
                                                      //       .roboto(
                                                      //     fontSize: 15,
                                                      //     color:
                                                      //     Colors.white,
                                                      //     fontWeight:
                                                      //     FontWeight
                                                      //         .w700,
                                                      //   ),
                                                      // ),
                                                      // SizedBox(
                                                      //   width: 10,
                                                      // ),
                                                      // Text(
                                                      //   getStatusText(
                                                      //       status),
                                                      //   style: CommonStyles
                                                      //       .requestTextStyle(
                                                      //     color:
                                                      //     getStatusColor(
                                                      //         status),
                                                      //   ),
                                                      // ),
                                                      //
                                                      // Spacer(),
                                                      // PopupMenuButton<int>(
                                                      //   color: Colors.white,
                                                      //   icon: Icon(Icons
                                                      //       .more_horiz_outlined,size: 25,color: Colors.white,),
                                                      //   onSelected:
                                                      //       (value) {
                                                      //     switch (value) {
                                                      //       case 1:
                                                      //         showBottomSheetWidget(
                                                      //             context,
                                                      //             EngineerViewRequest(data: product));
                                                      //         print(
                                                      //             "Option 1 Clicked");
                                                      //         break;
                                                      //       case 2:
                                                      //         showBottomSheetWidget(context, SpareRequest(serviceId:product['serviceRequestId'],data: product,));
                                                      //
                                                      //         print(
                                                      //             "Option 2 Clicked");
                                                      //         break;
                                                      //       case 3:
                                                      //         showBottomSheetWidget(
                                                      //             context,
                                                      //             EngineerViewRequest(data: product,close: true,));
                                                      //         // showBottomSheetWidget(context, ServiceHistoryWidget());
                                                      //         print(
                                                      //             "Option 3 Clicked");
                                                      //         break;
                                                      //     }
                                                      //   },
                                                      //   itemBuilder:
                                                      //       (context) => [
                                                      //     PopupMenuItem(
                                                      //       value: 1,
                                                      //       child: Text(
                                                      //         "View",
                                                      //         style: GoogleFonts.roboto(
                                                      //             fontWeight:
                                                      //             FontWeight
                                                      //                 .w500,
                                                      //             fontSize:
                                                      //             15),
                                                      //       ),
                                                      //     ),
                                                      //     // if (product['service_status'] == 1)
                                                      //     if (![3, 1,9,2].contains(product['service_status']))
                                                      //       PopupMenuItem(
                                                      //         value: 2,
                                                      //         child: Text(
                                                      //           "Spare Request",
                                                      //           style: GoogleFonts.roboto(
                                                      //               fontWeight: FontWeight
                                                      //                   .w500,
                                                      //               fontSize:
                                                      //               15),
                                                      //         ),
                                                      //       ),
                                                      //     if (product['service_status'] != 9 && product['service_status'] == 5)
                                                      //       PopupMenuItem(
                                                      //         value: 3,
                                                      //         child: Text(
                                                      //           "Close Request",
                                                      //           style: GoogleFonts.roboto(
                                                      //               fontWeight:
                                                      //               FontWeight
                                                      //                   .w500,
                                                      //               fontSize:
                                                      //               15),
                                                      //         ),
                                                      //       ),
                                                      //   ],
                                                      // )
                                                    ],
                                                  ),

                                                  Padding(
                                                    padding:
                                                    const EdgeInsets
                                                        .symmetric(
                                                        vertical:
                                                        4.0),
                                                    child: Row(
                                                      mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                      children: [
                                                        Text(
                                                          'Equipment: ${product['equipment'] ?? '--'}',
                                                          style: TextStyle(
                                                              color: Colors
                                                                  .white,
                                                              fontWeight:
                                                              FontWeight
                                                                  .w400,
                                                              fontSize:
                                                              11),
                                                        ),
                                                        SizedBox(
                                                            width: 16),
                                                        Text(
                                                          'Zone: ${product['region'] ?? '--'}',
                                                          style: TextStyle(
                                                              color: Colors
                                                                  .white,
                                                              fontWeight:
                                                              FontWeight
                                                                  .w400,
                                                              fontSize:
                                                              11),
                                                        ),
                                                      ],
                                                    ),
                                                  ),

                                                  Padding(
                                                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                    child: CommonRichText(
                                                        label: 'Item :',
                                                        value: product[
                                                        'spare_item'] ??
                                                            '--'),
                                                  ),
                                                  Padding(
                                                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                    child: CommonRichText(
                                                        label: 'Model : ',
                                                        value: product[
                                                        'model'] ??
                                                            '--'),
                                                  ),

                                                  Padding(
                                                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                    child: CommonRichText(
                                                        label: 'Part :',
                                                        value: product[
                                                        'partNo'] ??
                                                            '--'),
                                                  ),


                                            if (isExpanded ==
                                            index) ...[
                                            // Column(
                                            //     crossAxisAlignment:
                                            //     CrossAxisAlignment
                                            //         .start,
                                            //     children: [

                                              Padding(
                                                padding:
                                                const EdgeInsets
                                                    .symmetric(
                                                    vertical:
                                                    4.0),
                                                child:
                                                CommonRichText(
                                                  label:
                                                  'Defective SNo : ',
                                                  value: (product[
                                                  'defective_sr_no'] ??
                                                      '--'),
                                                ),
                                              ),


                                              Padding(
                                                padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                child: CommonRichText(
                                                    label: 'Remarks :',
                                                    value: product[
                                                    'remark'] ??
                                                        '--'),
                                              ),
                                              Padding(
                                                padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                child: CommonRichText(
                                                  label: 'Request On : ',
                                                  value: (product[
                                                  'created_at'] ??
                                                      '--'),
                                                ),
                                              ),

                                                  if (product[
                                                  'warranty_status'] ==
                                                      1)
                                                    Row(
                                                      mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                      children: [
                                                        Text(
                                                          'Under Warranty ',
                                                          style: CommonStyles
                                                              .requestTextStyle(
                                                              color: AppColors
                                                                  .primary),
                                                        ),
                                                        Text(
                                                          'Valid till  - ${product['expiry_of_warranty'] ?? '--'}',
                                                          style: CommonStyles
                                                              .requestTextStyle(
                                                              color: AppColors
                                                                  .container),
                                                        ),
                                                      ],
                                                    ),
                                                  if (product['warranty_status'] ==
                                                      0 &&
                                                      product['contract_status'] ==
                                                          1)
                                                    Row(
                                                      mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                      children: [
                                                        Text(
                                                          '${product['type_of_contract']}',
                                                          style: CommonStyles
                                                              .requestTextStyle(
                                                              color: AppColors
                                                                  .primary),
                                                        ),
                                                        // Text(
                                                        //   'Valid till  - ${product['expiry_of_warranty']}',
                                                        //   style: CommonStyles.requestTextStyle(
                                                        //       color: AppColors.black),
                                                        // ),
                                                      ],
                                                    ),

                                                  if (imageList
                                                      .isNotEmpty)
                                                    GestureDetector(
                                                      onTap: () {
                                                        setState(
                                                                () {
                                                              showImages =
                                                              !showImages; // toggle visibility
                                                            });
                                                      },
                                                      child: Icon(
                                                        showImages
                                                            ? Icons
                                                            .remove_red_eye_sharp
                                                            : Icons
                                                            .file_download,
                                                        color: Color(
                                                            0xFFC09500),
                                                      ),
                                                    ),

                                            if (showImages &&
                                            imageList
                                            .isNotEmpty)
                                      Wrap(
                                      spacing: 8,
                                      children:
                                      imageList.map(
                                              (imgUrl) {
                                            return GestureDetector(
                                              onTap: () =>
                                                  _launchURL(
                                                      imgUrl),
                                              child:
                                              ClipRRect(
                                                borderRadius:
                                                BorderRadius
                                                    .circular(8),
                                                child: Image
                                                    .network(
                                                  imgUrl,
                                                  height:
                                                  60,
                                                  width: 60,
                                                  fit: BoxFit
                                                      .cover,
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                    ),
                                      ],


                                                  // Equipment Name

                                                  // Pending
                                                  // Service Date: 25/01/2025remarks
                                                  // Engineer: Krishnaservice_date
                                                  // PH: +91 9876543210
                                                  Align(
                                                    alignment: Alignment
                                                        .bottomRight,
                                                    child: Text(status == 1 ?'Spare Approved' :status ==2 ?'Spare Rejected' : 'Pending',

                                                      style: TextStyle(
                                                        color:
                                                        status == 1 ? Colors.green :status ==2 ?Colors.red : Colors.yellow,),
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

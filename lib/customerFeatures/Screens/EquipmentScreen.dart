import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/controller/equipment_controller.dart';
import 'package:healthware/customerFeatures/equipmentWidget/ProductWidget.dart';
import 'package:healthware/customerFeatures/equipmentWidget/ServiceRequest.dart';
import 'package:healthware/ui/CommonBackground.dart';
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
      body: CommonBackground(
        child: Padding(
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
                return equipmentController.isLoading.value
                    ? Expanded(
                        child: CommonStyles.shimmerWidget()
                      )
                    : Expanded(
                        child: Padding(
                            padding: const EdgeInsets.all(0.0),
                            child: Obx(() {
                              print('sdfsbvbvae${equipmentController.filteredList}');
                             return (equipmentController.filteredList.isEmpty || equipmentController.errorMessage.isNotEmpty) ?
                             Center(
                               child:  Text(
                                 //(
                                   //equipmentController.errorMessage.isNotEmpty)?
                               'No Equipment Assigned',
                                       //:'Something Went Wrong',
                                 style: TextStyle(fontSize: 18),
                               ),
                             )


                                :
                             ListView.builder(
                                    // controller: _scrollController,
                                 itemCount:
                                        equipmentController.filteredList.length,
                                    //+ (equipmentController.isLoadingMore.value ? 1 : 0),
                                    itemBuilder: (context, index) {
                                      if (index ==
                                          equipmentController
                                              .filteredList.length) {
                                        return Center(
                                            child: CircularProgressIndicator());
                                      }

                                      final product =
                                          equipmentController.filteredList[index];

                                      //
                                      // itemCount: customerController.filteredcust.length +
                                      // (customerController.isLoadingMore.value ? 1 : 0),
                                      // itemBuilder: (context, index) {
                                      // if (index == customerController.filteredcust.length) {
                                      // return Center(child: CircularProgressIndicator());
                                      // }
                                      // final item = customerController.filteredcust[index];
                                      // final int itemId = item['id'];
                                      //

                                      return Padding(
                                          padding: EdgeInsets.symmetric(
                                              vertical: h * 0.002),
                                          child:

                                          GestureDetector(
                                          onTapDown: (TapDownDetails details) async {
                                          final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

                                          final selected = await showMenu<int>(
                                          context: context,
                                          position: RelativeRect.fromRect(
                                          details.globalPosition & const Size(40, 40), // touch area
                                          Offset.zero & overlay.size,
                                          ),
                                          items: [
                                          // PopupMenuItem(
                                          //
                                          //   value: 1,
                                          // child: Text("Service Request", style: GoogleFonts.roboto(fontWeight: FontWeight.w500, fontSize: 15)),
                                          // ),
                                          PopupMenuItem(
                                          value: 2,
                                          child: Text("Service History", style: GoogleFonts.roboto(fontWeight: FontWeight.w500, fontSize: 15)),
                                          ),
                                          PopupMenuItem(
                                          value: 3,
                                          child: Text("Product Feedback", style: GoogleFonts.roboto(fontWeight: FontWeight.w500, fontSize: 15)),
                                          ),
                                          ],
                                          elevation: 8.0,
                                          );

                                          if (selected != null) {
                                          switch (selected) {
                                          case 1:
                                          showBottomSheetWidget(context, ServiceRequestWidget(data: product, fromEquipment: true,));
                                          break;
                                          case 2:
                                            showBottomSheetWidget(context, ServiceHistoryWidget(data: product, customerId: product['id'],));
                                          break;
                                          case 3:
                                          showBottomSheetWidget(context, ProductFeedBackwidget(data: product));
                                          break;
                                          }
                                          }
                                          },
                                          child: Card(

                                             // elevation: 0.5,
                                            color: Colors.black12, // frosted effect

                                              shape:  RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(12.0),
                                                  side: BorderSide(color: Colors.white, width: 1), // white border

                                              ),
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

                                              child:
                                              Padding(
                                                padding: EdgeInsets.symmetric(
                                                    horizontal: w * 0.02, vertical: h * 0.01),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(
                                                          "${product['equipment']}",
                                                          style: GoogleFonts
                                                              .roboto(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                  fontSize: 16,color: Colors.white),
                                                        ),
                                                   Icon(Icons
                                                            .more_horiz_outlined,size: 25,color: Colors.white),                                                      ],
                                                    ),
                                                    // Text(
                                                    //   "Model: ${product['model']}",
                                                    //   style: GoogleFonts.roboto(
                                                    //       fontWeight:
                                                    //           FontWeight.w400),
                                                    // ),
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                                                      child: CommonRichEquipmentText(label:"Serial No: ", value: product['serial_no'],)



                                                    ),
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                      child: Row(
                                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                        children: [
                                                        CommonRichEquipmentText(label:"Purchased Date: ", value: product['Date_of_installation'],),
                                                         CommonRichEquipmentText(label:"Model: ", value: product['model'],)

                                                          // Text(
                                                          //   "Purchased Date:${product['Date_of_installation']}",
                                                          //   style: GoogleFonts.roboto(
                                                          //       fontWeight:
                                                          //       FontWeight.w500, fontSize: 15,color: Colors.white),
                                                          // ),
                                                          // Text(
                                                          //   "Model:${product['model']}",
                                                          //   style: GoogleFonts.roboto(
                                                          //       fontWeight:
                                                          //       FontWeight.w400, fontSize: 14,color: Colors.white),
                                                          // ),
                                                        ],
                                                      ),
                                                    ),


                                                    if(product['warranty_status'] == 1)

                                                      Column(
                                                     mainAxisAlignment: MainAxisAlignment.start,
                                                      children: [
                                                        SizedBox(height: 8),
                                                        CommonRichEquipmentText(label:"Warranty Till: ", value: product['expiry_of_warranty'],)

                                                        // Text(
                                                        //   "Warranty Till:${product['expiry_of_warranty']}",
                                                        //   style: GoogleFonts.roboto(
                                                        //       fontWeight:
                                                        //       FontWeight.w400, fontSize: 14,color: Colors.white),
                                                        // ),

                                                      ],
                                                      ),
                                                        if((product['warranty_status'] == 0) && product['contract_status'] == 1)
                                                        Column(
                                                          crossAxisAlignment: CrossAxisAlignment.start,

                                                          children: [
                                                            SizedBox(height: 8),
                                                            CommonRichEquipmentText(label:"Contract Till: ", value: product['contract_end_date'],),

                                                            // Text(
                                                            //   "Contract Till:${product['contract_end_date']}",
                                                            //   style: GoogleFonts.roboto(
                                                            //       fontWeight: FontWeight.w400, fontSize: 14,color: Colors.white),
                                                            // ),

                                                            SizedBox(height: 7,),

                                                            Text(
                                                              "Service Exclusions:",
                                                              style: GoogleFonts.roboto(
                                                                fontWeight: FontWeight.w400,
                                                                fontSize: 14,
                                                                color: Colors.white,
                                                              ),
                                                            ),
                                                            SizedBox(height: 4),
                                                            Text(
                                                              "1. Spare parts cost is not included.\n2. Damage due to misuse is not covered.",
                                                              style: GoogleFonts.roboto(
                                                                fontWeight: FontWeight.w400,
                                                                fontSize: 14,
                                                                color: Colors.white70,
                                                              ),
                                                            ),
                                                            SizedBox(height: 4)
                                                          ],
                                                        ),
                                                    //if(product['warranty_status'] == 1)

                                                    Align(alignment: Alignment.centerRight,child: Text(product['warranty_status'] == 1 ? 'Warranty' : (product['contract_status'] == 1) ? product['type_of_contract']:'',
                                                      style: GoogleFonts.roboto(
                                                          fontWeight: FontWeight.w500, fontSize: 14,color:  Colors.grey.shade300),),

                                                    )
                                                    // Text(
                                                    //   "Purchased Date:${product['Date_of_installation']}",
                                                    //   style: GoogleFonts.roboto(
                                                    //       fontWeight:
                                                    //       FontWeight.w400),
                                                    // ),
                                                  ],
                                                ),
                                              ),
                                                                                    ),
                                            ),
                                          ),
                                      );
                                    });
                              }
                            )));
              }),
            ],
          ),
        ),
      ),
    );
  }
}

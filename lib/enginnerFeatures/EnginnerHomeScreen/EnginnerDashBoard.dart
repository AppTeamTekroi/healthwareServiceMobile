import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:healthware/enginnerFeatures/enginnerNavBar.dart';

import '../../Login/login_controller.dart';
import '../../customerFeatures/userController.dart';
import '../../ui/CommonBackground.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/headers.dart';
import '../engineeruserController.dart';

class EngDashboard extends StatefulWidget {
  const EngDashboard({super.key});

  @override
  State<EngDashboard> createState() => _EquipmentScreenState();
}

class _EquipmentScreenState extends State<EngDashboard> {
  EngineerUserController upc = Get.put(EngineerUserController());

  final List<String> images = [
    AppImagePaths.dashboard,
    AppImagePaths.dashboard,
    AppImagePaths.dashboard,
    AppImagePaths.dashboard,
    AppImagePaths.dashboard,

  ];
  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      body: LoginBackground(
        child: Column(
          children: [
            SizedBox(height: h*0.019,),
            CommonHeader(Colors.black),

            SizedBox(height: h*0.012,),
            Container(
              height: h*0.24,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24), // Ensures rounded corners
              ),
              child: ClipRRect( // Moves clipping outside PageView
                borderRadius: BorderRadius.circular(24),
                child: PageView.builder(
                  physics: BouncingScrollPhysics(),
                  scrollDirection: Axis.horizontal,
                  controller: upc.pageController,
                  onPageChanged: (index) {
                    setState(() {
                      upc.idx.value = index;
                    });
                  },
                  itemCount: images.length, // Use actual list length
                  itemBuilder: (context, index) {
                    return Image.asset(
                      images[index],
                      fit: BoxFit.cover, // Prevents stretching, fills while keeping aspect ratio
                    );
                  },
                ),
              ),
            ),


            Container(
              height: 8,
              // width: 200,
              child: ListView.builder(
                physics: BouncingScrollPhysics(),
                scrollDirection: Axis.horizontal,
                itemCount: 5,
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  return Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 5.0),
                    child: Container(
                      height: 5,
                      width: 8,
                      decoration: BoxDecoration(
                          color: upc.idx.value == index
                              ? AppColors.primary
                              : Colors.grey,
                          borderRadius: BorderRadius.circular(100)),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Equipment List",style: GoogleFonts.roboto(fontWeight: FontWeight.w700,fontSize: 18),),
                      // Container(
                      //   decoration: BoxDecoration(
                      //       borderRadius: BorderRadius.circular(7),
                      //       color: AppColors.primary
                      //   ),
                      //   child: Icon(
                      //     Icons.add,
                      //     size: 24,
                      //     color: Colors.white,
                      //   ),
                      // ),

                    ],
                  ),
                  SizedBox(height: h*0.015),

                  Container(
                    margin: EdgeInsets.only(right: 0, left: 0),
                    decoration: BoxDecoration(
                      // color: AppColors.primary,
                      // color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      border:
                      Border.all(color: Colors.grey.shade300),
                    ),

                    child: Padding(
                      padding: const EdgeInsets.only(left: 10, right: 5),
                      child: TextField(
                        decoration: InputDecoration(

                            prefixIcon: Icon(Icons.search_sharp,color: Color(0xFF6B7f80),size:29),
                            hintText: "Search ",
                            hintStyle: GoogleFonts.roboto(fontSize: 18, fontWeight: FontWeight.w400),
                            border: InputBorder.none,
                            suffixIcon: Icon(Icons.tune,color: Color(0xFFCDD4D4),size:29,)

                          //Obx(
                          // () => customerController.filteredcust.isNotEmpty
                          // ?
                          //     Padding(
                          //   padding: const EdgeInsets.only(top: 15),
                          //   child: Padding(
                          //     padding: const EdgeInsets.only(left: 8, right: 8),
                          //     child: Text(
                          //       'Search',
                          //       style: TextStyle(fontSize: 15),
                          //     ),
                          //   ),
                          // ),
                          //     : Icon(
                          //   Icons.search,
                          //   color: Colors.grey,
                          // ),
                          //   ),
                        ),
                        onChanged: (val) {
                          print(';hitting in page');

                          if(val.length > 5) {
                            // customerController.searchQuery.value = val;

                            //  _fetchData();
                          }
                          // customerController.filteredcust.value = customerController.customerslist
                          // .where((item) => item["card_name"]
                          // .toLowerCase()
                          // .contains(val.toLowerCase()))
                          // .toList();
                        },
                        //   customerController.searchProductByName(val);
                        // },
                      ),
                    ),
                    // actions: [
                    //  // if (widget.customerId != null)
                    //     Padding(
                    //       padding: const EdgeInsets.only(right: 15),
                    //       child: GestureDetector(
                    //         child: FaIcon(
                    //           FontAwesomeIcons.barcode,
                    //           color: Colors.black,
                    //         ),
                    //       ),
                    //     ),
                    //  // if (widget.customerId != null)
                    //     Padding(
                    //       padding: const EdgeInsets.only(right: 10),
                    //       child: GestureDetector(
                    //         onTap: () {
                    //           //   Get.to(() => CartScreen(customerId: widget.customerId));
                    //         },
                    //         child: Icon(
                    //           Icons.shopping_cart_outlined,
                    //           color: Colors.black,
                    //         ),
                    //       ),
                    //     ),
                    // ],
                  ),
                  SizedBox(height: h*0.015),

                  Container(
                    // shape: RoundedRectangleBorder(
                    //   borderRadius: BorderRadius.circular(25), // Rounded corners
                    // ),
                    //elevation: 0.8,
                    child: Padding(
                      padding:  EdgeInsets.symmetric(vertical: h *0.01),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Equipment Name",style: GoogleFonts.roboto(fontWeight: FontWeight.w500,fontSize: 17),),

                              PopupMenuButton<int>(
                                color: Colors.white,
                                icon: Icon(Icons.more_horiz_outlined), // Three-dot menu icon
                                onSelected: (value) {
                                  if (value == 1) {
                                    print("Option 1 Clicked");
                                  } else if (value == 2) {
                                    print("Option 2 Clicked");
                                  }else if (value == 3) {
                                    print("Option 2 Clicked");
                                  }else if (value == 4) {
                                    print("Option 2 Clicked");
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 1,
                                    child: Text("Edit",style: GoogleFonts.roboto(fontWeight: FontWeight.w500,fontSize: 15),),
                                  ),
                                  PopupMenuItem(
                                    value: 2,
                                    child: Text("Service Request",style: GoogleFonts.roboto(fontWeight: FontWeight.w500,fontSize: 15),),
                                  ),
                                  PopupMenuItem(
                                    value: 2,
                                    child: Text("Service History",style: GoogleFonts.roboto(fontWeight: FontWeight.w500,fontSize: 15),),
                                  ), PopupMenuItem(
                                    value: 2,
                                    child: Text("Product FeedBack",style: GoogleFonts.roboto(fontWeight: FontWeight.w500,fontSize: 15),),
                                  ),
                                ],
                              )

                            ],
                          ),
                          Text("Purchased Date: @5/01/2025",style:GoogleFonts.roboto(fontWeight: FontWeight.w400),)
                        ],
                      ),
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),

    );
  }
}

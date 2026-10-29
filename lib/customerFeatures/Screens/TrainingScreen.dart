import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/CommonBackground.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/headers.dart';

class Trainingscreen extends StatefulWidget {
  const Trainingscreen({super.key});

  @override
  State<Trainingscreen> createState() => _TrainingscreenState();
}

class _TrainingscreenState extends State<Trainingscreen> {
  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;


    return Scaffold(
        appBar: AppBar(   backgroundColor: Colors.white,   title:
        Text("Training",style: GoogleFonts.roboto(fontWeight: FontWeight.w700,fontSize: 18),
    ),),

      body: CommonBackground(
        //padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              SizedBox(height: h*0.019,),
              CommonHeader(Colors.white),

              SizedBox(height: h*0.012,),
              // Row(
              //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //   children: [
              //     Text("Training",style: GoogleFonts.roboto(fontWeight: FontWeight.w700,fontSize: 18),),
              //     // Container(
              //     //   decoration: BoxDecoration(
              //     //       borderRadius: BorderRadius.circular(7),
              //     //       color: AppColors.primary
              //     //   ),
              //     //   child: Icon(
              //     //     Icons.add,
              //     //     size: 24,
              //     //     color: Colors.white,
              //     //   ),
              //     // ),
              //
              //   ],
              // ),
              SizedBox(height: h*0.015),

              // Container(
              //   margin: EdgeInsets.only(right: 0, left: 0),
              //   decoration: BoxDecoration(
              //     // color: AppColors.primary,
              //     // color: Colors.white,
              //     borderRadius: BorderRadius.circular(30),
              //     border:
              //     Border.all(color: Colors.grey.shade300),
              //   ),
              //
              //   child: Padding(
              //     padding: const EdgeInsets.only(left: 10, right: 5),
              //     child: TextField(
              //       decoration: InputDecoration(
              //
              //           prefixIcon: Icon(Icons.search_sharp,color: Color(0xFF6B7f80),size:29),
              //           hintText: "Search ",
              //           hintStyle: GoogleFonts.roboto(fontSize: 18, fontWeight: FontWeight.w400),
              //           border: InputBorder.none,
              //           suffixIcon: Icon(Icons.tune,color: Color(0xFFCDD4D4),size:29,)
              //
              //         //Obx(
              //         // () => customerController.filteredcust.isNotEmpty
              //         // ?
              //         //     Padding(
              //         //   padding: const EdgeInsets.only(top: 15),
              //         //   child: Padding(
              //         //     padding: const EdgeInsets.only(left: 8, right: 8),
              //         //     child: Text(
              //         //       'Search',
              //         //       style: TextStyle(fontSize: 15),
              //         //     ),
              //         //   ),
              //         // ),
              //         //     : Icon(
              //         //   Icons.search,
              //         //   color: Colors.grey,
              //         // ),
              //         //   ),
              //       ),
              //       onChanged: (val) {
              //         print(';hitting in page');
              //
              //         if(val.length > 5) {
              //           // customerController.searchQuery.value = val;
              //
              //           //  _fetchData();
              //         }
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
            //  ),
              SizedBox(height: h*0.015),

              Card(
                elevation: 0.5,
                color: Colors.black12,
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
                    child: Row(

                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          margin: EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Image.asset(AppImagePaths.applogo, fit: BoxFit.contain),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text("USG",style: GoogleFonts.roboto(fontWeight: FontWeight.w500,fontSize: 17,color: Colors.white),),

                                  PopupMenuButton<int>(
                                    color: Colors.white,
                                    icon: Icon(Icons.more_horiz_outlined,color: Colors.white), // Three-dot menu icon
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
                                        child: Text("pdf",style: GoogleFonts.roboto(fontWeight: FontWeight.w500,fontSize: 15),),
                                      ),
                                      PopupMenuItem(
                                        value: 2,
                                        child: Text("Viedo",style: GoogleFonts.roboto(fontWeight: FontWeight.w500,fontSize: 15),),
                                      ),
                                      PopupMenuItem(
                                        value: 2,
                                        child: Text("Brochure",style: GoogleFonts.roboto(fontWeight: FontWeight.w500,fontSize: 15),),
                                      ),
                                    ],
                                  )

                                ],
                              ),
                              Text("Purchased Date: @5/01/2025",style:GoogleFonts.roboto(fontWeight: FontWeight.w400,color: Colors.white),)
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),

    );
  }
}

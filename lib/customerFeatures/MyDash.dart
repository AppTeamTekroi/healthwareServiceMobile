import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:healthware/Login/login_controller.dart';
import 'package:healthware/customerFeatures/userController.dart';
import 'package:healthware/ui/widgets/CommonWidget.dart';

import '../../ui/CommonBackground.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/headers.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';

import 'controller/global_controller.dart';

class MyDashboard extends StatefulWidget {
  const MyDashboard({super.key});

  @override
  State<MyDashboard> createState() => _EquipmentScreenState();
}

class _EquipmentScreenState extends State<MyDashboard> {
  UserController upc = Get.put(UserController());
  GlobalController gc =Get.put(GlobalController());
  final List<String> images = [
    AppImagePaths.dashboard,
    AppImagePaths.dashboard,
    AppImagePaths.dashboard,
    AppImagePaths.dashboard,
    AppImagePaths.dashboard,

  ];
  List<String> names = [
    'Contact Support',
    'Manage Profile',
    'Report an Issue'

  ];

  List listImages = [
    AppImagePaths.contact,

    AppImagePaths.profile,

    AppImagePaths.issue,


  ];

  List<double> width = [
    40.0,
    40.0,
    46.0,

  ];
  List<double> height = [
    40.0,
    40.0,
    43.0,

  ];
//second


  bool _dialogShown = false;

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      body: CommonBackground(
        child: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: h*0.019,),
              CommonHeader(Colors.white),
              SizedBox(height: h*0.012,),
              Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  // Main PageView with Images
                  Container(
                    height: h * 0.18,
                    width:  w ,
                    clipBehavior: Clip.hardEdge,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: ClipRRect(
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
                        itemCount: images.length,
                        itemBuilder: (context, index) {
                          return
                            Container(
                              color: Colors.red.shade50,
                            );


                          Image.asset(
                            images[index],
                            fit: BoxFit.cover,
                          );
                        },
                      ),
                    ),
                  ),

                  // Dots Indicator
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(images.length, (index) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: AnimatedContainer(
                            duration: Duration(milliseconds: 300),
                            height: 8,
                            width: upc.idx.value == index ? 16 : 8,
                            decoration: BoxDecoration(
                              color: upc.idx.value == index ? Colors.red : Colors.grey,
                              borderRadius: BorderRadius.circular(100),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),




              SizedBox(height: h*0.03,),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Service & Support',
                    style: GoogleFonts.roboto(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    )




                ),
              ),
              SizedBox(height: h*0.02,),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Left: New Service Block
                  // Container(
                  //   width: w* 0.5,
                  //   height:  h * 0.2,
                  //   padding: EdgeInsets.all(12),
                  //   decoration: BoxDecoration(
                  //     color: Colors.white,
                  //     borderRadius: BorderRadius.circular(16),
                  //     boxShadow: [
                  //       BoxShadow(
                  //         color: Colors.black12,
                  //         blurRadius: 6,
                  //         offset: Offset(2, 2),
                  //       ),
                  //     ],
                  //   ),
                  //   child: Column(
                  //     mainAxisSize: MainAxisSize.min,
                  //     children: [
                  //       Text(
                  //         'New Service',
                  //         style: TextStyle(
                  //           fontSize: 14,
                  //           fontWeight: FontWeight.bold,
                  //         ),
                  //         textAlign: TextAlign.center,
                  //       ),
                  //       SizedBox(height: 8),
                  //       Image.asset(
                  //         AppImagePaths.newservice,
                  //         height: 80,
                  //         width: 70,
                  //         fit: BoxFit.contain,
                  //       ),
                  //     ],
                  //   ),
                  // ),


                  Container(
                    width: w * 0.45,
                    height: h * 0.25,
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 6,
                          offset: Offset(2, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            'Request Service',
                            style: CommonStyles.requestTextStyle(weight: FontWeight.w700)
                        ),
                        SizedBox(height: 8),
                        Expanded(
                          child: Stack(
                            children: [
                              Positioned(
                                top: 0,
                                left: 0,
                                right: w * 0.15,
                                child: Text(
                                  'Swift action for all your service needs',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: Colors.black54,
                                  ),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Image.asset(
                                  AppImagePaths.newservice,
                                  width: w * 0.29,
                                  height: h * 0.15,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),








                  // Right: Column with two blocks
                  Column(
                    children: [
                      // Active Service Block
                      Container(
                        width: w * 0.4,
                        height: h * 0.14,
                        padding: EdgeInsets.only(left: 12, top: 12, bottom: 12),
                        margin: EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 6,
                              offset: Offset(2, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Main text content
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      'Track Request',
                                      style: CommonStyles.requestTextStyle(weight: FontWeight.w700)

                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'View and manage ongoing service tasks effectively.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Image.asset(
                              AppImagePaths.track,
                              width: w * 0.1,
                              height: h * 0.15,
                              fit: BoxFit.contain,
                            ),
                            // Green vertical "Active" strip
                            // Container(
                            //   width: 20,
                            //   child: Column(
                            //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            //     children: [
                            //       // Red Circle
                            //       Container(
                            //         width: 10,
                            //         height: 10,
                            //         decoration: BoxDecoration(
                            //           color: Colors.red,
                            //           shape: BoxShape.circle,
                            //         ),
                            //       ),
                            //
                            //       // Line between red and yellow
                            //       Container(
                            //         width: 2,
                            //         height: 20,
                            //         color: Colors.grey.shade400,
                            //       ),
                            //
                            //       // Yellow Circle
                            //       Container(
                            //         width: 10,
                            //         height: 10,
                            //         decoration: BoxDecoration(
                            //           color: Colors.yellow,
                            //           shape: BoxShape.circle,
                            //         ),
                            //       ),
                            //
                            //       // Line between yellow and green
                            //       Container(
                            //         width: 2,
                            //         height: 20,
                            //         color: Colors.grey.shade400,
                            //       ),
                            //
                            //       // Green Circle
                            //       Container(
                            //         width: 10,
                            //         height: 10,
                            //         decoration: BoxDecoration(
                            //           color: Colors.green,
                            //           shape: BoxShape.circle,
                            //         ),
                            //       ),
                            //     ],
                            //   ),
                            // ),


                          ],
                        ),
                      ),

                      // Part Request Block
                      Container(
                        width: w * 0.4,
                        height: h * 0.1,
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 6,
                              offset: Offset(2, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Image.asset(
                              AppImagePaths.spares,
                              width: w * 0.09,
                              height: h * 0.09,
                              fit: BoxFit.contain,
                            ),
                            // Icon(
                            //   Icons.build_circle_outlined, // or use Icons.inventory
                            //   color: Colors.deepOrange,
                            //   size: 28,
                            // ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Spare Requests',
                                style: CommonStyles.requestTextStyle(weight: FontWeight.w700),

                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      )

                    ],
                  ),
                ],
              ),


              SizedBox(height: h*0.012,),


              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Services Card
                  Container(
                    width: w * 0.43,
                    height: h * 0.1,
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 6,
                          offset: Offset(2, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  'Service Requests',
                                  style: CommonStyles.requestTextStyle(weight: FontWeight.w700)

                              ),
                              SizedBox(height: 4),
                              Text(
                                'Overview',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8),
                        Image.asset(
                          AppImagePaths.service,
                          width: w * 0.12,
                          height: h * 0.11,
                          fit: BoxFit.contain,
                        ),
                      ],
                    ),
                  ),

                  SizedBox(width: 12), // spacing between cards

                  // Service Feedback Card
                  Container(
                    width: w * 0.43,
                    height: h * 0.11,
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 6,
                          offset: Offset(2, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Feedback Center',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Share your service experience.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8),
                        Image.asset(
                          AppImagePaths.servicefeedback,
                          width: w * 0.1,
                          height: h * 0.15,
                          fit: BoxFit.contain,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: h*0.017,),


              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Product & Training',
                    style: GoogleFonts.roboto(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    )
                ),
              ),

              SizedBox(height: h * 0.012),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      // Training Card
                      Container(

                        width: w * 0.43,
                        height: h * 0.13,
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 6,
                              offset: Offset(2, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      'Training',
                                      style: CommonStyles.requestTextStyle(weight: FontWeight.w700)

                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Access learning videos and guides.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.black54,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 8),
                            Image.asset(
                              AppImagePaths.training,
                              width: w * 0.15,
                              height: h * 0.1,
                              fit: BoxFit.contain,
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 12), // space between the two cards

                      // Product Feedback Card
                      Container(
                        width: w * 0.43,
                        height: h * 0.1,
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 6,
                              offset: Offset(2, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      'Rating',
                                      style: CommonStyles.requestTextStyle(weight: FontWeight.w700)

                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Share your product rating.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.black54,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 8),
                            Image.asset(
                              AppImagePaths.productfeedback,
                              width: w * 0.11,
                              height: h * 0.1,
                              fit: BoxFit.contain,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(width: 12), // spacing between columns

                  Container(
                    width: w * 0.4,
                    height: h * 0.25,
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 6,
                          offset: Offset(2, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            'Equipments',
                            style: CommonStyles.requestTextStyle(weight: FontWeight.w700)

                        ),
                        SizedBox(height: 8),
                        Expanded(
                          child: Stack(
                            children: [
                              Positioned(
                                top: 0,
                                left: 0,
                                right: w * 0.15,
                                child: Text(
                                  'Details about tools and hardware used.',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: Colors.black54,
                                  ),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Image.asset(
                                  AppImagePaths.loginScreenLogo,
                                  width: w * 0.29,
                                  height: h * 0.15,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Equipment Card

                ],
              ),


              SizedBox(height: h*0.03,),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Account & Support',
                    style: GoogleFonts.roboto(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    )
                ),
              ),


              SizedBox(height: h*0.012,),



              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(8.0),
                  child: GridView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisExtent: 100, // slightly increased for better spacing
                      crossAxisSpacing: 8.0,
                      mainAxisSpacing: 8.0,
                    ),
                    itemCount: 3,
                    itemBuilder: (context, index) => GestureDetector(
                      onTap: () {
                        // handle index-based navigation here
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Image.asset(
                              listImages[index],
                              width: width[index],
                              height: height[index],
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            names[index],
                            style: CommonStyles.requestTextStyle(weight: FontWeight.w500),

                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),


              SizedBox(height: h*0.13,),





            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Your scan logic here
        },
        icon: Image.asset(
          AppImagePaths.scan,
          height: 30,
          width: 29,
        ),
        label: Text(
          "Scan and Request Service", // Updated title
          style: CommonStyles.requestTextStyle(weight: FontWeight.w500),
        ),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30), // Rounded corners
          side: BorderSide(
            color: Colors.red.shade100, // Border color
            width: 2.0, // Border width
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

}

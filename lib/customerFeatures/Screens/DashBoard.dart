import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:healthware/Login/login_controller.dart';
import 'package:healthware/customerFeatures/Screens/ContactScreen.dart';
import 'package:healthware/customerFeatures/Screens/TrainingScreen.dart';
import 'package:healthware/ui/widgets/CommonWidget.dart';

import '../../ui/CommonBackground.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/headers.dart';
import '../controller/global_controller.dart';
import '../equipmentWidget/NewServiceRequestWidget.dart';
import '../userController.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _EquipmentScreenState();
}

class _EquipmentScreenState extends State<Dashboard> {
  UserController upc = Get.put(UserController());
  GlobalController gc =Get.put(GlobalController());
  // final List<String> images = [
  //   AppImagePaths.dashboard,
  //   AppImagePaths.dashboard,
  //   AppImagePaths.dashboard,
  //   AppImagePaths.dashboard,
  //   AppImagePaths.dashboard,
  //
  // ];
  List<String> names = [
    'Contact Support',
    'Manage Profile',
    'Report an Issue'

  ];
  List<String> Servicenames = [
    'Service',
    'Enquiry',
    'Training',
    'Contact',



  ];
  // List<IconData> serviceImages = [
  //   Icons.add_circle_outline,       // New Service
  //   Icons.track_changes_outlined,   // Track
  //
  //   Icons.build_outlined,           // Service
  //   Icons.school_outlined,          // Training
  // ];

  List serviceImages = [
    AppImagePaths.service,

    AppImagePaths.track,

    AppImagePaths.training,
    AppImagePaths.contact,

    AppImagePaths.spares,
    AppImagePaths.loginScreenLogo1,

    AppImagePaths.servicefeedback,
    AppImagePaths.productfeedback,
  ];
  List<String> productnames = [
    'Training',
    'Rating',
    'Report an Issue'

  ];
  List productImages = [
    AppImagePaths.training,

    AppImagePaths.productfeedback,

    AppImagePaths.spares,


  ];
  List listImages = [
    AppImagePaths.contact,

    AppImagePaths.profile,

    AppImagePaths.issue,


  ];

  List<double> width = [
    60.0,
    60.0,
    60.0,
    60.0,



  ];
  List<double> height = [
    65.0,
    66.0,
    62.0,
    62.0, 40.0, 40.0, 40.0, 40.0,
  ];
//second


  bool _dialogShown = false;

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
              SizedBox(height: h*0.019,),
              CommonHeader(Colors.white),

              SizedBox(height: h*0.01,),


              // Stack(
              //   alignment: Alignment.bottomCenter,
              //   children: [
              //     // Main PageView with Images
              //     Container(
              //       height: h * 0.22,
              //       //   width:  w * 0.999,
              //       clipBehavior: Clip.hardEdge,
              //       decoration: BoxDecoration(
              //         borderRadius: BorderRadius.circular(24),
              //       ),
              //       child: ClipRRect(
              //         borderRadius: BorderRadius.circular(24),
              //         child: PageView.builder(
              //           physics: BouncingScrollPhysics(),
              //           scrollDirection: Axis.horizontal,
              //           controller: upc.pageController,
              //           onPageChanged: (index) {
              //             setState(() {
              //               upc.idx.value = index;
              //             });
              //           },
              //           itemCount: images.length,
              //           itemBuilder: (context, index) {
              //             return
              //
              //
              //             Image.asset(
              //               images[index],
              //               fit: BoxFit.cover,
              //             );
              //           },
              //         ),
              //       ),
              //     ),
              //
              //     // Dots Indicator
              //     Padding(
              //       padding: const EdgeInsets.only(bottom: 12.0),
              //       child: Row(
              //         mainAxisAlignment: MainAxisAlignment.center,
              //         children: List.generate(images.length, (index) {
              //           return Padding(
              //             padding: const EdgeInsets.symmetric(horizontal: 4.0),
              //             child: AnimatedContainer(
              //               duration: Duration(milliseconds: 300),
              //               height: 8,
              //               width: upc.idx.value == index ? 16 : 8,
              //               decoration: BoxDecoration(
              //                 color: upc.idx.value == index ? Colors.red : Colors.grey,
              //                 borderRadius: BorderRadius.circular(100),
              //               ),
              //             ),
              //           );
              //         }),
              //       ),
              //     ),
              //   ],
              // ),

              SizedBox(height: h*0.15,),

              Container(
                decoration: BoxDecoration(
                  //  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(8.0),
                child: GridView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisExtent: h*0.14,
                    crossAxisSpacing:h* 0.035,
                    mainAxisSpacing: h* 0.06,
                  ),
                  itemCount: 4,
                  itemBuilder: (context, index) => GestureDetector(
                    onTap: () {
                      if(index == 0){
                        showBottomSheetWidget(
                          context,
                          NewServiceRequestWidget(
                            fromEquipment: true,
                            newService: true,
                          ),

                        );
                      }
                      if(index == 1){
                        showBottomSheetWidget(
                          context,
                          NewServiceRequestWidget(
                            fromEquipment: true,
                            newService: true,
                            enquiry: true,
                          ),

                        );
                      }
                      if(index == 2){
                        Get.to(()=> Trainingscreen());
                      }
                      if(index == 3){
                        Get.to(()=> Contactscreen());

                      }


                    },
                    child: Container(
                        height: 150,

                        decoration: BoxDecoration(
                          borderRadius:
                          BorderRadius.circular(15),
                          // border: Border.all(width: 1),
                          // color: Colors.white
                          //   color: Colors.white30, // frosted effect

                        ),
                        child: Column(
                          mainAxisAlignment:
                          MainAxisAlignment.center,
                          children: [

                            Image.asset(
                              serviceImages[index], // assuming you're using `serviceIcons`
                              // color: Colors.red,   // Or AppColors.primary
                              width: width[index],
                              height: height[index],

                              fit: BoxFit.fill,
                            ),

                            const SizedBox(
                              height: 5,
                            ),

                            Text(
                              Servicenames[index],
                              style:
                              // Using Roboto as an example; you can change it to any supported font
                              GoogleFonts.robotoMono(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white
                              ),

                              textAlign: TextAlign.center,
                            ),
                          ],
                        )
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),

    );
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
}
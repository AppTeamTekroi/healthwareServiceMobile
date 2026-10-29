
import "package:flutter/material.dart";
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/Login/login_controller.dart';
import 'package:healthware/customerFeatures/Screens/ContactScreen.dart';
import 'package:healthware/customerFeatures/Screens/DashBoard.dart';
import 'package:healthware/customerFeatures/Screens/TrainingScreen.dart';
import 'package:healthware/customerFeatures/controller/global_controller.dart';
import 'package:healthware/customerFeatures/equipmentWidget/notificationWidget.dart';
import 'package:healthware/customerFeatures/userController.dart';
import 'package:shared_preferences/shared_preferences.dart';


import '../Login/loginScreen.dart';
import '../ui/Buttons/button.dart';
import '../ui/assets/app_assets.dart';
import '../ui/color/appColor.dart';
import 'Screens/EquipmentScreen.dart';
import 'Screens/ProfileScreen.dart';
import 'Screens/ServiceScreen.dart';
import 'controller/equipment_controller.dart';


class BottomNav extends StatefulWidget {
  const BottomNav({Key? key}) : super(key: key);

  @override
  State<BottomNav> createState() => _BottomNavState();
}
class _BottomNavState extends State<BottomNav> {
  UserController uc = Get.put(UserController());
  LoginController lc = Get.put(LoginController());
  GlobalController gc =  Get.put(GlobalController());


  @override
  void initState() {
    super.initState();
    getUserName();
   gc.fetchData();
   gc.profileList();
  }

  int _selectedIndex = 0;
  bool _isProfileSelected = false;

  List<Widget> pages = [
    Dashboard(),
    EquipmentScreen(),
    Servicescreen(),
    Profile(),
   // Contactscreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
      _isProfileSelected = false;
      uc.pageNumber.value = index;
    });
  }
  Future<bool> _onWillPop() async {
    if (_selectedIndex != 0) {
      // If the current page is not the HomeScreen, navigate back to it.
      setState(() {
        _selectedIndex = 0;
      });
      uc.pageNumber.value = 0;
      return false; // Do not exit the app.
    }
    return true; // Exit the app if already on the HomeScreen.
  }
  String name = "Loading...";

  Future<void> getUserName() async {

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? storedName = prefs.getString('name');
    print("Fetched Name from SharedPreferences: $storedName"); // Debug log

    setState(() {
      name = storedName ?? 'Unknown';
    });
    print("Updated Name in UI: $name"); // Debug log
  }
  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;


    return  PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          return;
        }
        bool shouldPop = await _onWillPop();
        if (shouldPop) {
          Navigator.of(context).pop(result); // exit the app
        }
      },


      child:Scaffold(
        // appBar: AppBar(
        //   backgroundColor: Colors.white,
        //   automaticallyImplyLeading: false,
        //   title: Row(
        //     children: [
        //       SizedBox(width: w * 0.02), // Slight padding from left
        //       Image.asset(AppImagePaths.applogo, width: 47, height: 20),
        //       SizedBox(width: w * 0.02),
        //       Text(
        //         "SERVICE AND SUPPORT",
        //         style: GoogleFonts.oswald(
        //           fontSize: 15,
        //           fontWeight: FontWeight.bold,
        //           color: Colors.grey.shade600,
        //         ),
        //       ),
        //       Spacer(), // Push notification bell to the far right
        //       GestureDetector(
        //         onTap: () => showModalBottomSheet(
        //           isScrollControlled: true,
        //           context: context,
        //           builder: (context) => Padding(
        //             padding: EdgeInsets.only(
        //               bottom: MediaQuery.of(context).viewInsets.bottom,
        //             ),
        //             child: Notificationwidget(),
        //           ),
        //         ),
        //         child: Stack(
        //           alignment: Alignment.topRight,
        //           children: [
        //             Padding(
        //               padding: EdgeInsets.only(right: w * 0.02),
        //               child: Image.asset(AppImagePaths.bell, height: h * 0.04, width: w * 0.07),
        //             ),
        //             Positioned(
        //               right: 4,
        //               top: 2,
        //               child: Container(
        //                 width: w * 0.025,
        //                 height: w * 0.025,
        //                 decoration: BoxDecoration(
        //                   color: Colors.red,
        //                   shape: BoxShape.circle,
        //                 ),
        //               ),
        //             ),
        //           ],
        //         ),
        //       ),
        //     ],
        //   ),
        //   leading: Builder(
        //     builder: (context) => GestureDetector(
        //       onTap: () {
        //         Scaffold.of(context).openDrawer();
        //       },
        //       child: Padding(
        //         padding: EdgeInsets.all(14),
        //         child: Image.asset(
        //           AppImagePaths.menu,
        //           height: Get.height * 0.04,
        //           width: Get.width * 0.05,
        //         ),
        //       ),
        //     ),
        //   ),
        // ),

        // appBar: AppBar(
        //   backgroundColor: Colors.white,
        //   automaticallyImplyLeading: false,
        //   title: Stack(
        //     alignment: Alignment.center,
        //     children: [
        //       // Left icon (drawer/menu)
        //       Align(
        //         alignment: Alignment.centerLeft,
        //         child: Builder(
        //           builder: (context) => GestureDetector(
        //             onTap: () {
        //               Scaffold.of(context).openDrawer();
        //             },
        //             child: Padding(
        //               padding: EdgeInsets.all(14),
        //               child: Image.asset(
        //                 AppImagePaths.menu,
        //                 height: Get.height * 0.04,
        //                 width: Get.width * 0.05,
        //               ),
        //             ),
        //           ),
        //         // GestureDetector(
        //         //   onTap: () {
        //         //
        //         //     Scaffold.of(context).openDrawer();
        //         //   },
        //         //   child: Padding(
        //         //     padding: EdgeInsets.all(8),
        //         //     child: Image.asset(AppImagePaths.menu,  height: Get.height * 0.04,
        //         //                 width: Get.width * 0.05,),
        //         //   ),
        //         // ),
        //       ),
        //       ),
        //       // Center title with logo and text
        //       Row(
        //         mainAxisSize: MainAxisSize.min,
        //         children: [
        //           Image.asset(AppImagePaths.applogo, width: 47, height: 20),
        //           SizedBox(width: 8),
        //           Text(
        //             "SERVICE AND SUPPORT",
        //             style: GoogleFonts.oswald(
        //               fontSize: 15,
        //               fontWeight: FontWeight.bold,
        //               color: Colors.grey.shade600,
        //             ),
        //           ),
        //         ],
        //       ),
        //
        //       // Right icon (bell/notification)
        //       Align(
        //         alignment: Alignment.centerRight,
        //         child: GestureDetector(
        //           onTap: () => showModalBottomSheet(
        //             isScrollControlled: true,
        //             context: context,
        //             builder: (context) => Padding(
        //               padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        //               child: Notificationwidget(),
        //             ),
        //           ),
        //           child: Stack(
        //             alignment: Alignment.topRight,
        //             children: [
        //               Padding(
        //                 padding: EdgeInsets.all(8),
        //                 //               child: Image.asset(AppImagePaths.bell, height: h * 0.04, width: w * 0.07),
        //
        //                 child: Image.asset(AppImagePaths.bell, height: 24, width: 24),
        //               ),
        //               Positioned(
        //                 right: 6,
        //                 top: 7,
        //                 child: Container(
        //                   width: 8,
        //                   height: 8,
        //                   decoration: BoxDecoration(
        //                     color: Colors.red,
        //                     shape: BoxShape.circle,
        //                   ),
        //                 ),
        //               ),
        //             ],
        //           ),
        //         ),
        //       ),
        //     ],
        //   ),
        // ),
        // appBar: AppBar(
        //   backgroundColor: Colors.white,
        //
        //   automaticallyImplyLeading: false,
        //   title: Row(
        //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
        //     children: [
        //       Row(
        //         children: [
        //           SizedBox(width: w*0.03),
        //
        //           Image.asset(AppImagePaths.applogo, width: 47, height: 20),
        //           SizedBox(width: w*0.02),
        //           Text(
        //             "SERVICE AND SUPPORT",
        //             style: GoogleFonts.oswald(
        //                 fontSize: 15, fontWeight: FontWeight.bold, color: Colors.grey.shade600),
        //           ),
        //         ],
        //       ), // Replace with your logo
        //       Padding(
        //         padding: EdgeInsets.symmetric(horizontal: w *0.0002),
        //         child: GestureDetector(
        //             onTap: ()=> showModalBottomSheet(
        //               isScrollControlled: true,
        //               context: context,
        //               builder: (context) => Padding(
        //                 padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        //                 child:  Notificationwidget(),
        //               ),
        //             ),
        //
        //             child:
        //             Stack(
        //               children: [
        //                 Image.asset(AppImagePaths.bell, height: h*0.09, width: w*0.05), // Bell icon
        //                 Positioned(
        //                   right: 0,
        //                   top: 0,
        //                   child: Container(
        //                     width:  w*0.025, // Adjust size as needed
        //                     height:  h*0.08,
        //                     decoration: BoxDecoration(
        //                       color: Colors.red, // Notification dot color
        //                       shape: BoxShape.circle,
        //                     ),
        //                   ),
        //                 ),
        //               ],
        //             )
        //         ),
        //       ),
        //     ],
        //   ),
        //   leading: Builder(
        //     builder: (context) => GestureDetector(
        //       onTap: () {
        //         Scaffold.of(context).openDrawer();
        //       },
        //       child: Padding(
        //         padding: EdgeInsets.all(18),
        //         child: Image.asset(AppImagePaths.menu, height: Get.height * 0.05, width: Get.width * 005),
        //       ),
        //     ),
        //   ),
        // ),

      appBar: AppBar(
      backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: Stack(
          alignment: Alignment.center,
          children: [
            // Left icon (drawer/menu)
            Align(
              alignment: Alignment.centerLeft,
              child:Builder(
                          builder: (context) => GestureDetector(
                            onTap: () {
                              Scaffold.of(context).openDrawer();
                            },
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: Image.asset(
                                AppImagePaths.menu,
                                height: Get.height * 0.04,
                                width: Get.width * 0.05,
                              ),
                            ),
                          ),


              //
              // GestureDetector(
              //   onTap: () {
              //     Scaffold.of(context).openDrawer();
              //   },
              //   child: Padding(
              //     padding: EdgeInsets.all(8),
              //     child: Image.asset(AppImagePaths.menu, height: 24, width: 24),
              //   ),
               ),
            ),

            // Center title with logo and text
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(AppImagePaths.applogo, width: 47, height: 20),
                SizedBox(width: 8),
                Text(
                  "SERVICE AND SUPPORT",
                  style: GoogleFonts.oswald(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),

            // Right icon (bell/notification)
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () => showModalBottomSheet(
                  isScrollControlled: true,
                  context: context,
                  builder: (context) => Padding(
                    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
                    child: Notificationwidget(),
                  ),
                ),
                child: Stack(
                  alignment: Alignment.topRight,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Image.asset(AppImagePaths.bell, height: 24, width: 24),
                    ),
                    Positioned(
                      right: 6,
                      top: 7,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
        body: _isProfileSelected ? Profile() : pages[_selectedIndex],

        bottomNavigationBar:   ClipRect(

          child: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            showSelectedLabels: true,
            showUnselectedLabels: true,
            selectedItemColor: Colors.red,
            unselectedItemColor:  Colors.black,
            selectedFontSize: 13,
            unselectedFontSize: 10,
            unselectedLabelStyle: GoogleFonts.roboto(
              fontWeight: FontWeight.w500,

            ),
            selectedLabelStyle: GoogleFonts.roboto(
              fontWeight: FontWeight.w600,
            ),
            elevation: 0,
            backgroundColor: AppColors.white,
            items: <BottomNavigationBarItem>[
              BottomNavigationBarItem(
                icon: _buildNavIcon(AppImagePaths.icon1, false),
                activeIcon: _buildNavIcon(AppImagePaths.icon1, true),
                label: 'Dashboard',
              ),
              BottomNavigationBarItem(
                icon: _buildNavIcon(AppImagePaths.icon2, false),
                activeIcon: _buildNavIcon(AppImagePaths.icon2, true),
                label: 'Equipment',
              ),
              BottomNavigationBarItem(
                icon: _buildNavIcon(AppImagePaths.icon3, false),
                activeIcon: _buildNavIcon(AppImagePaths.icon3, true),
                label: 'Service',
              ),
              BottomNavigationBarItem(
                icon:  Icon(Icons.perm_identity, color:  Colors.grey.shade500,size: 27,),
              //  _buildNavIcon(AppImagePaths.icon4, false),
                activeIcon: Icon(Icons.perm_identity, color: AppColors.primary),
              //  _buildNavIcon(AppImagePaths.icon4, true),
                label: 'Profile',
              ),
              // BottomNavigationBarItem(
              //   icon: _buildNavIcon(AppImagePaths.icon5, false),
              //   activeIcon: _buildNavIcon(AppImagePaths.icon5, true),
              //   label: 'Contact',
              // ),

            ],

            currentIndex: _selectedIndex,  // Ensure valid index
            onTap: _onItemTapped,
          ),
        ),

        drawer: SizedBox(

            width: w*0.6,

            child: Drawer(
              backgroundColor: Colors.white,

              child: ListView(
              padding: EdgeInsets.zero,
              children: [
                DrawerHeader(
                  decoration: BoxDecoration(color: Colors.white),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white,
                        child: ClipOval(
                          child: Image.asset(AppImagePaths.kims, fit: BoxFit.cover, width: 50, height: 50),
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text("$name@gmail.com", style: TextStyle(fontSize: 14, color: Colors.grey)),
                    ],
                  ),
                ),
                ListTile(
                  leading: Icon(Icons.perm_identity, color: Colors.grey[600]),
                  title: Text('Profile', style: GoogleFonts.roboto(fontWeight: FontWeight.w500, color: AppColors.text)),
                  onTap: () {
                    setState(() {
                    //  _isProfileSelected = true; // Show Profile Page
                    });
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: Image.asset(AppImagePaths.icon2, width: 24),
                  title: Text('Equipment'),
                  onTap: () {
                  //  _onItemTapped(1);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: Image.asset(AppImagePaths.icon3, width: 24),
                  title: Text('Service'),
                  onTap: () {
                  //  _onItemTapped(2);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: Image.asset(AppImagePaths.icon4, width: 24),
                  title: Text('Training'),
                  onTap: () {
                  //  _onItemTapped(3);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: Image.asset(AppImagePaths.icon5, width: 24),
                  title: Text('Contact'),
                  onTap: () {
                  //  _onItemTapped(4);
                    Navigator.pop(context);
                  },
                ),
    SizedBox(height: h*0.25,),
    Padding(
    padding: const EdgeInsets.only(left: 20,right: 20),
    child: ButtonBS(

    title: 'Logout',
    textColor: Colors.white,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    width: w * 0.8,
    height: h * 0.055,
    // width: width * 0.39,
    // height: height * 0.04,
    padding: 5.0,
    backgroundColor: AppColors.primary,
    borderRadius: 25,
    prefixIcon: Icons.logout,
    prefixIconColor:  Colors.white,
    separatePrefixIcon: 6,

    onPressed: () async {
     final response = await lc.logOutUser();
     if(response == true) {
       final SharedPreferences prefs =
       await SharedPreferences.getInstance();
       await prefs.setString('token', '');
       await prefs.setInt('userId', 0);
       await prefs.setString('name', '');
       await prefs.setInt('loginType', 0);

       String? accessToken = prefs.getString('access_token');
       print(
           'Access Token after clearing: $accessToken');
       Get.offAll(() => const LoginScreen());
     }else{
       Get.snackbar("Unable to LogOut", "Try again !");
     }
    })
    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _buildNavIcon(String assetPath, bool isActive) {
  return ColorFiltered(
    colorFilter: ColorFilter.mode(
      isActive ? AppColors.primary : Colors.grey.shade500,
      BlendMode.srcIn,
    ),
    child: Image.asset(
      assetPath,
      width: 24,
      height: 24,
    ),
  );
}

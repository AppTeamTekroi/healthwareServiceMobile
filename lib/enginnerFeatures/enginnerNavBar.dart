
import "package:flutter/material.dart";
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/Login/login_controller.dart';

import '../customerFeatures/controller/global_controller.dart';
import '../customerFeatures/equipmentWidget/notificationWidget.dart';
import '../ui/ProfileBottomSheet.dart';
import '../ui/assets/app_assets.dart';
import '../ui/color/appColor.dart';
import '../ui/loading.dart';
import 'Engcontroller/enginnerService_controller.dart';
import 'Engcontroller/enginnerSpare_controlller.dart';
import 'EnginnerHomeScreen/EnginnerDashBoard.dart';
import 'EnginnerHomeScreen/EnginnerServiceScreen.dart';
import 'EnginnerHomeScreen/ProfileScreen.dart';
import 'EnginnerHomeScreen/SparesScreen.dart';
import 'EnginnerHomeScreen/TrainingScreen.dart';
import 'engineeruserController.dart';

class EnginnerBottomNav extends StatefulWidget {
  const EnginnerBottomNav({Key? key}) : super(key: key);

  @override
  State<EnginnerBottomNav> createState() => _BottomNavState();
}
class _BottomNavState extends State<EnginnerBottomNav> {
  EngineerUserController uc = Get.put(EngineerUserController());
  LoginController lc = Get.put(LoginController());
  GlobalController gc =  Get.put(GlobalController());
  EnginnerserviceController serviceController = Get.put(EnginnerserviceController());
  EnginnerSpareController spareController = Get.put(EnginnerSpareController());


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefetch());
  }

  Future<void> _prefetch() async {
    LoadingOverlay.show('Loading...');
    try {
      await Future.wait([
        serviceController.engineerServiceList(context),
        spareController.RequestedSpares(context, null),
        spareController.SpareList(context),
        gc.profileList(),
      ]);
    } finally {
      LoadingOverlay.hide();
    }
  }

  Future<void> _refreshCurrentTab() async {
    if (!mounted) return;
    LoadingOverlay.show('Refreshing...');
    try {
      switch (_selectedIndex) {
        case 0:
          await Future.wait([
            serviceController.engineerServiceList(context),
            spareController.RequestedSpares(context, null),
          ]);
          break;
        case 1:
          await serviceController.engineerServiceList(context);
          break;
        case 2:
          await spareController.RequestedSpares(context, null);
          break;
        case 3:
          break;
        case 4:
          await gc.profileList();
          break;
      }
    } finally {
      LoadingOverlay.hide();
    }
  }

  int _selectedIndex = 0;

  List<Widget> get pages => [
        EngineerDashboard(onOpenAllServices: () => _onItemTapped(1)),
        Enginnerservicescreen(),
        SparesScreen(),
        EngTrainingscreen(),
        EngProfile(),
      ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
      uc.pageNumber.value = index;
    });
  }
  Future<bool> _onWillPop() async {
    if (_selectedIndex != 0) {
      setState(() {
        _selectedIndex = 0;
      });
      uc.pageNumber.value = 0;
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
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

        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          automaticallyImplyLeading: false,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: AppColors.hwSlate200),
          ),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  SizedBox(width: w * 0.03),
                  Image.asset(AppImagePaths.applogo, width: 47, height: 20),
                  SizedBox(width: w * 0.02),
                  Text(
                    'SERVICE AND SUPPORT',
                    style: GoogleFonts.oswald(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.hwSlate900,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.only(right: w * 0.01),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // GestureDetector(
                    //   onTap: _refreshCurrentTab,
                    //   child: Icon(Icons.refresh_rounded,
                    //       size: 24, color: AppColors.hwSlate900),
                    // ),
                    // const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () => showModalBottomSheet(
                        useSafeArea: true,
                        isScrollControlled: true,
                        context: context,
                        backgroundColor: Colors.white,
                        shape: const RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(16)),
                        ),
                        builder: (context) => Padding(
                          padding: EdgeInsets.only(
                              bottom: MediaQuery.of(context).viewInsets.bottom),
                          child: Notificationwidget(),
                        ),
                      ),
                      child: Stack(
                        children: [
                          Icon(Icons.notifications_none_rounded,
                              size: 24, color: AppColors.hwSlate900),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () => ProfileBottomSheet.show(context),
                      child: Icon(Icons.account_circle_outlined,
                          size: 26, color: AppColors.hwSlate900),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        body: ColoredBox(
          color: AppColors.hwBg,
          child: IndexedStack(
            index: _selectedIndex,
            children: pages,
          ),
        ),

        bottomNavigationBar: ClipRect(

          child: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            showSelectedLabels: true,
            showUnselectedLabels: true,
            selectedItemColor: Colors.black,
            unselectedItemColor: AppColors.text,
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
                icon: Icon(Icons.dashboard_outlined,
                    size: 24, color: AppColors.text),
                activeIcon: Icon(Icons.dashboard_rounded,
                    size: 24, color: AppColors.primary),
                label: 'Dashboard',
              ),
              BottomNavigationBarItem(
                icon: _buildNavIcon(AppImagePaths.icon3, false),
                activeIcon: _buildNavIcon(AppImagePaths.icon3, true),
                label: 'Service',
              ),
              BottomNavigationBarItem(
                icon: _buildNavIcon(AppImagePaths.service, false),
                activeIcon: _buildNavIcon(AppImagePaths.service, true),
                label: 'Spare',
              ),
              BottomNavigationBarItem(
                icon: _buildNavIcon(AppImagePaths.icon4, false),
                activeIcon: _buildNavIcon(AppImagePaths.icon4, true),
                label: 'Training',
              ),
              BottomNavigationBarItem(
                icon:  Icon(Icons.perm_identity, color:  Colors.black,size: 24,),
                activeIcon: Icon(Icons.perm_identity, color: AppColors.primary),
                label: 'Profile',
              ),
            ],

            currentIndex: _selectedIndex,  // Ensure valid index
            onTap: _onItemTapped,
          ),
        ),
      ),
    );
  }
}

Widget _buildNavIcon(String assetPath, bool isActive) {
  return ColorFiltered(
    colorFilter: ColorFilter.mode(
      isActive ? AppColors.primary : AppColors.text,
      BlendMode.srcIn,
    ),
    child: Image.asset(
      assetPath,
      width: 24,
      height: 24,
    ),
  );
}


import "package:flutter/material.dart";
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/Login/login_controller.dart';

import '../enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import '../customerFeatures/controller/global_controller.dart';
import '../customerFeatures/equipmentWidget/notificationWidget.dart';
import '../ui/ProfileBottomSheet.dart';
import '../ui/assets/app_assets.dart';
import '../ui/color/appColor.dart';
import '../ui/loading.dart';
import 'ManagerController/managerService_controller.dart';
import 'ManagerScreen/ManagerDashbord.dart';
import 'ManagerScreen/ManagerEquipmentScreen.dart';
import 'ManagerScreen/ManagerServiceScreen.dart';
import 'ManagerScreen/ManagerSparesScreen.dart';
import 'manageruserController.dart';




class ManagerBottomNav extends StatefulWidget {
  const ManagerBottomNav({Key? key}) : super(key: key);

  @override
  State<ManagerBottomNav> createState() => _BottomNavState();
}
class _BottomNavState extends State<ManagerBottomNav> {
  ManagerUserController uc = Get.put(ManagerUserController());
  LoginController lc = Get.put(LoginController());
  GlobalController gc =  Get.put(GlobalController());
  final ManagerServiceController msc = Get.put(ManagerServiceController());
  EnginnerSpareController spareController = Get.put(EnginnerSpareController());


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefetch());
    // Dashboard KPI taps (e.g. Rejected) jump to the Service tab.
    ever(msc.openServiceTabSignal, (_) {
      if (!mounted) return;
      setState(() {
        _selectedIndex = 1;
        uc.pageNumber.value = 1;
      });
    });
    ever(msc.openSpareTabSignal, (_) {
      if (!mounted) return;
      setState(() {
        _selectedIndex = 3;
        uc.pageNumber.value = 3;
      });
    });
  }

  Future<void> _prefetch() async {
    final ctx = context;
    LoadingOverlay.show('Loading...');
    try {
      await Future.wait([
        msc.fetchOverview(ctx),
        msc.serviceList(ctx, null),
        msc.fetchCustomers(ctx),
        spareController.RequestedSpares(ctx, null),
      ]);
      if (!mounted) return;
      await msc.fetchAllEquipments(ctx);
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
          await msc.fetchOverview(context);
          break;
        case 1:
          await msc.serviceList(context, null);
          break;
        case 2:
          await msc.fetchAllEquipments(context);
          break;
        case 3:
          await spareController.RequestedSpares(context, null);
          break;
      }
    } finally {
      LoadingOverlay.hide();
    }
  }

  int _selectedIndex = 0;

  final List<Widget> pages = [
    ManagerDashboard(),
    ManagerServicescreen(),
    const ManagerEquipmentScreen(),
    ManagerSparesScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
      uc.pageNumber.value = index;
    });
    if (index == 3) {
      spareController.RequestedSpares(context, null);
    }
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
                  SizedBox(width: w*0.03),
                  Image.asset(AppImagePaths.applogo, width: 47, height: 20),
                  SizedBox(width: w*0.02),
                  Text(
                    "SERVICE AND SUPPORT",
                    style: GoogleFonts.oswald(
                        fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.hwSlate900),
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
                      child: Icon(Icons.account_circle_rounded,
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

        bottomNavigationBar:   ClipRect(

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
                icon: _buildNavIcon(AppImagePaths.icon1, false),
                activeIcon: _buildNavIcon(AppImagePaths.icon1, true),
                label: 'Dashboard',
              ),

              BottomNavigationBarItem(
                icon: _buildNavIcon(AppImagePaths.icon3, false),
                activeIcon: _buildNavIcon(AppImagePaths.icon3, true),
                label: 'Service',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.precision_manufacturing_outlined,
                    color: AppColors.text, size: 24),
                activeIcon: Icon(Icons.precision_manufacturing,
                    color: AppColors.primary, size: 24),
                label: 'Contracts',
              ),
              BottomNavigationBarItem(
                icon: _buildNavIcon(AppImagePaths.service, false),
                activeIcon: _buildNavIcon(AppImagePaths.service, true),
                label: 'Spare',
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

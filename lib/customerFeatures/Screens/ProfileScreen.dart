import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/controller/global_controller.dart';

import '../../ui/Buttons/button.dart';
import '../../ui/CommonBackground.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../equipmentWidget/profileWidget.dart';
import 'package:get/get.dart';


class Profile extends StatefulWidget {
  const Profile({super.key});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {

  GlobalController gc = Get.find<GlobalController>();


  @override
  Widget build(BuildContext context) {
    final h = MediaQuery
        .of(context)
        .size
        .height;
    final w = MediaQuery
        .of(context)
        .size
        .width;

    return Scaffold(
      body: CommonBackground(
        // padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: SingleChildScrollView(
            child: Obx(() {
              // if (gc.isLoading2.value) {
              //   return Center(child: CircularProgressIndicator());
              // }
              // if (gc.profile.isEmpty || gc.errorMessage2.isNotEmpty) {
              //   return Center(
              //     child: Text(gc.errorMessage2.isNotEmpty
              //         ? 'Error: ${gc.errorMessage2.value}'
              //         : 'Something Went Wrong'),
              //   );
              // }

              var profileData = gc
                  .profile; // ✅ Store profile data for easier access

              return Padding(
                padding: const EdgeInsets.all(4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SizedBox(height: h * 0.019),
                    // Row(
                    //   mainAxisAlignment: MainAxisAlignment.start,
                    //   children: [
                    //     CircleAvatar(
                    //       radius: 25,
                    //       backgroundColor: Colors.white,
                    //       child: Image.asset(AppImagePaths.kims, fit: BoxFit.cover),
                    //     ),
                    //     SizedBox(width: w * 0.02),
                    //     Column(
                    //       crossAxisAlignment: CrossAxisAlignment.start,
                    //       children: [
                    //         Text(
                    //           profileData['name']?.trim() ?? 'No Name',
                    //           style: GoogleFonts.roboto(
                    //               fontSize: 18, fontWeight: FontWeight.w700,color: Colors.white),
                    //         ),
                    //         Text(
                    //           "Hello, Welcome back to your account.",
                    //           style: TextStyle(
                    //               fontSize: 13, color: Colors.white),
                    //         ),
                    //       ],
                    //     ),
                    //   ],
                    // ),
                    // SizedBox(height: h * 0.012),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(''),
                        // Text("Profile", style: GoogleFonts.roboto(
                        //     fontWeight: FontWeight.bold, fontSize: 16,color: Colors.white)),
                        GestureDetector(
                          onTap: () =>
                              showModalBottomSheet(
                                isScrollControlled: true,
                                context: context,
                                builder: (context) =>
                                    Padding(
                                      padding: EdgeInsets.only(
                                          bottom: MediaQuery
                                              .of(context)
                                              .viewInsets
                                              .bottom),
                                      child: ProfileWidget(),
                                    ),
                              ),
                          child: Icon(Icons.edit, color: Colors.white,
                              size: 27),
                        ),
                      ],
                    ),
                    SizedBox(height: h * 0.01),
                    _profileRow("NAME", profileData['name']),
                    _profileRow("PHONE", profileData['mobile']),
                    _profileRow("EMAIL", profileData['email'] ?? 'Not Provided'),

                    _profileRow("HOSPITAL", profileData['hospital_name']),
                    _profileRow("BRANCH", profileData['branch']),
                    _profileRow("ADDRESS", profileData['address']),
                    _profileRow("CITY", profileData['city']),
                    SizedBox(height: h * 0.08),
                    // Center(
                    //   child: Container(
                    //     height: h * 0.35,
                    //     width: w * 0.72,
                    //     child: Image.asset(AppImagePaths.loginScreenLogo1),
                    //   ),
                    // ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _profileRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.roboto(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 5),
    // ClipRRect(
    // borderRadius: BorderRadius.circular(12),
    // child: BackdropFilter(
    // filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8), // blur intensity
    // child:
          Container(
           // height: 90,
                decoration: BoxDecoration(
                  color: Colors.black12, // frosted effect
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 1),
                ),
                child: TextFormField(
                  initialValue: value ?? "N/A",
                  readOnly: true,
                  style: GoogleFonts.roboto(color: Colors.white,fontSize: 14,fontWeight: FontWeight.w400),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                        vertical: 10, horizontal: 12),
                  ),
                ),

          ),
        ],
      ),
    );
  }

}
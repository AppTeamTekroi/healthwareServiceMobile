import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/controller/global_controller.dart';

import '../../customerFeatures/equipmentWidget/profileWidget.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/CommonBackground.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/headers.dart';
import '../../ui/widgets/CommonWidget.dart';
import 'package:get/get.dart';


class EngProfile extends StatefulWidget {
  const EngProfile({super.key});

  @override
  State<EngProfile> createState() => _ProfileState();
}

class _ProfileState extends State<EngProfile> {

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

            var profileData = gc.profile; // ✅ Store profile data for easier access

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: h * 0.019),

                Padding(
                  padding: const EdgeInsets.symmetric( horizontal: 25),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Text("Profile", style: GoogleFonts.roboto(
                          fontWeight: FontWeight.bold, fontSize: 16,color: Colors.white)),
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
                        child: Icon(Icons.edit, color: Colors.grey.shade300,
                            size: 27),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: h * 0.01),
                _profileRow("Name", profileData['name']),
                _profileRow("Phone", profileData['mobile']),
                _profileRow("Email", profileData['email'] ?? 'Not Provided'),

                 // SizedBox(height: h * 0.08),
                // SizedBox(
                //   height: h * 0.012,
                // ),


                Padding(
                  padding: const EdgeInsets.symmetric( horizontal: 25),
                  child: Container(
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        color: Colors.black12,
                        // border: Border.all(color: Colors.white)
                  ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.start, children: [

                      Padding(
                        padding: const EdgeInsets.only(top: 18.0),
                        child: Text(
                          " Company Address", // Equivalent to @string/diplomat
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16, // Equivalent to android:textSize="16sp"
                            // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                            fontFamily: 'Roboto',
                            fontWeight: FontWeight.bold,
                            height: 1.0, // Equivalent to line height = box height
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          "Serene Towers, 8-2-623/A, Road No.10, Banjara Hills, Hyderabad – 500 034. Telangana, India.", // Equivalent to @string/diplomat
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14, // Equivalent to android:textSize="16sp"
                            // color: AppColors.text,  // Equivalent to android:textColor="#212124"
                            fontFamily: 'Roboto',
                            fontWeight: FontWeight.w500,
                            height: 1.0, // Equivalent to line height = box height
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            Text(
                              "Phone", // Equivalent to @string/diplomat
                              style: TextStyle(
                                fontSize: 16, // Equivalent to android:textSize="16sp"
                                // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                                fontFamily: 'Roboto',
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                height: 1.0, // Equivalent to line height = box height
                              ),
                            ),
                            Text(
                              "+91 40-2331-8224",
                              style: TextStyle(
                                fontSize: 14, // Equivalent to android:textSize="16sp"
                                // color: Color(0xFF969696),  // Equivalent to android:textColor="#212124"
                                fontFamily: 'Roboto',
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                height: 1.0, // Equivalent to line height = box height
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            Text(
                              "Fax", // Equivalent to @string/diplomat
                              style: TextStyle(
                                fontSize: 16, // Equivalent to android:textSize="16sp"
                                // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                                fontFamily: 'Roboto',
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                height: 1.0, // Equivalent to line height = box height
                              ),
                            ),
                            Text(
                              "+91 40-2331-8227", // Equivalent to @string/diplomat
                              style: TextStyle(
                                fontSize: 14, // Equivalent to android:textSize="16sp"
                                //  color: Color(0xFF969696),  // Equivalent to android:textColor="#212124"
                                fontFamily: 'Roboto',
                                color: Colors.white,

                                fontWeight: FontWeight.bold,
                                height: 1.0, // Equivalent to line height = box height
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(children: [
                            Text(
                              "Email", // Equivalent to @string/diplomat
                              style: TextStyle(
                                fontSize: 16, // Equivalent to android:textSize="16sp"
                                // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                                fontFamily: 'Roboto',
                                color: Colors.white,

                                fontWeight: FontWeight.bold,
                                height: 1.0, // Equivalent to line height = box height
                              ),
                            ),
                          ])),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            // Text(
                            //   "Email", // Equivalent to @string/diplomat
                            //   style: TextStyle(
                            //     fontSize: 16,  // Equivalent to android:textSize="16sp"
                            //     color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                            //     fontFamily: 'Roboto',
                            //     fontWeight: FontWeight.bold,
                            //     height: 1.0, // Equivalent to line height = box height
                            //   ),
                            // ),
                            // SizedBox(width: 10),

                            GestureDetector(
                              // onTap: () => _launchEmail("info@healthwareindia.com"),
                              child: Text(
                                "info@healthwareindia.com", // Equivalent to @string/diplomat
                                style: TextStyle(
                                  fontSize:
                                  14, // Equivalent to android:textSize="16sp"
                                  color: Colors.white, // Blue color for link
                                  decoration: TextDecoration
                                      .underline, // Underline for link effect
                                  decorationColor: Colors.white70,
                                  fontWeight: FontWeight.bold,
                                  height:
                                  1.0, // Equivalent to line height = box height
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                              "Website", // Equivalent to @string/diplomat
                              style: TextStyle(
                                fontSize: 16, // Equivalent to android:textSize="16sp"
                                //  color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                                fontFamily: 'Roboto',
                                color: Colors.white,

                                fontWeight: FontWeight.bold,
                                height: 1.0, // Equivalent to line height = box height
                              ),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            //  SizedBox(width: 10),
                            GestureDetector(
                              // onTap: () => _launchURL("https://healthwareindia.com/"),
                              child: Text(
                                "www.healthwareindia.com", // Equivalent to @string/diplomat
                                style: TextStyle(
                                  fontSize:
                                  14, // Equivalent to android:textSize="16sp"
                                  color: Colors.white, // Blue color for link
                                  decoration: TextDecoration
                                      .underline, // Underline for link effect
                                  decorationColor: Colors.white70,
                                  fontFamily: 'Roboto',
                                  fontWeight: FontWeight.bold,
                                  height:
                                  1.0, // Equivalent to line height = box height
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
                SizedBox(
                  height: h * 0.05,
                ),
                // Center(
                //   child: Container(
                //     height: h * 0.35,
                //     width: w * 0.72,
                //     child: Image.asset(AppImagePaths.loginScreenLogo1),
                //   ),
                // ),
              ],
            );
          }),
        ),
      ),
    );
  }

  // Widget _profileRow(String label, String? value) {
  //   return Padding(
  //     padding: EdgeInsets.symmetric(vertical: 5, horizontal: 10),
  //     child: Row(
  //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //       children: [
  //         Text(label,
  //             style: GoogleFonts.roboto(
  //                 fontSize: 15,
  //                 fontWeight: FontWeight.bold,
  //                 color: AppColors.container)),
  //         Text(value ?? "N/A", style: GoogleFonts.roboto(fontSize: 16,color: Colors.white,fontWeight: FontWeight.w500)),
  //       ],
  //     ),
  //   );
  // }
  Widget _profileRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.roboto(
              fontSize: 15,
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
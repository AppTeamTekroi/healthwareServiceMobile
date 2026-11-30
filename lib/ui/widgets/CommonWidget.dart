import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import 'package:get/get.dart';
import '../color/appColor.dart';

class CommonWidget extends StatelessWidget {
  //final double width;
  final Widget child;

  const CommonWidget({
    Key? key,
  //  required this.width,
    required this.child,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {

    return Container(
      width: MediaQuery.of(context).size.width,
      height: 53,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(25),
      ),
      child: child,
    );
  }
}

class CommonStyles {

  static void showSnackbar({required bool status, required String message}) {
    Get.snackbar(
      status ? "Success" : "Error",
      "",
      snackPosition: SnackPosition.BOTTOM, // ✅ Display at the bottom
      backgroundColor:  AppColors.white, // ✅ Success (green) or error color
      colorText: Colors.black,
      borderColor: status ? Colors.green : Colors.red,
      borderWidth: 1.5,
      duration: Duration(seconds: 3), // ✅ Auto-dismiss after 3 seconds
      icon: Icon(
        status ? Icons.check_circle : Icons.error, // ✅ Tick icon for success, error icon otherwise
        color: Colors.green.shade900,
      ),
      snackStyle: SnackStyle.FLOATING, // ✅ Floating style snackbar
      titleText: Text(
        status ? "Success" : "Error",
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
      ),
      messageText: Text(
        message,
        style: TextStyle(fontSize: 14, color: Colors.black54),
      ),
    );
  }
//Color(0xFF17B54C)
  static TextStyle requestTextStyle({Color? color,FontWeight? weight}) {
    return GoogleFonts.roboto(

            //Colors.text,
        fontSize: 14,
        fontWeight: weight ?? FontWeight.w400,
        color :  color ?? AppColors.black,


    );

  }
  static TextStyle requestTextStyleOutline({Color? color,FontWeight? weight}) {
    return GoogleFonts.roboto(

      //Colors.text,
      fontSize: 14,
      fontWeight: weight ?? FontWeight.w400,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color =  (color ?? Colors.white),


    );

  }

  static const Color listingFill = Color(0x59000000);

  static ShapeBorder listingCardShape({Color border = Colors.white}) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: border, width: 1),
    );
  }

  static BoxDecoration listingPanel({Color border = Colors.white}) {
    return BoxDecoration(
      color: listingFill,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: border, width: 1),
    );
  }

  static Widget listingEmpty(String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      children: [
        const SizedBox(height: 140),
        Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.roboto(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  static Widget shimmerWidget() {
    return ListView.builder(
      itemCount: 2, // shimmer count
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Container(
                      // height: 100,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius:
                        BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 4, horizontal: 8),
                    child: Container(
                      height: 20,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius:
                        BorderRadius.circular(7),
                      ),
                    ),
                  ),
                  Padding(
                    padding:
                    const EdgeInsets.only(bottom: 10),
                    child: Container(
                      height: 30,
                      width: 80,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius:
                        BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
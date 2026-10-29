import 'package:flutter/material.dart';
import 'package:flutter_rating_stars/flutter_rating_stars.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/color/appColor.dart';
import '../../ui/widgets/CommonWidget.dart';

class ProductFeedBackwidget extends StatefulWidget {
  final dynamic data;

  const ProductFeedBackwidget({Key? key,this.data = ''}): super(key: key);

  @override
  State<ProductFeedBackwidget> createState() => _ProductFeedBackwidgetState();
}

class _ProductFeedBackwidgetState extends State<ProductFeedBackwidget> {
  final TextEditingController _feedbackController = TextEditingController();
  double value = 3;

    @override
    Widget build(BuildContext context) {
      final width = MediaQuery
          .of(context)
          .size
          .width;
      final height = MediaQuery
          .of(context)
          .size
          .height;
      return Container(
          width: width,
          height: height * 0.5,
          decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
          topLeft: Radius.circular(22),
      topRight: Radius.circular(22),
      ),
      ),
      child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
      const SizedBox(height: 10),
      Center(
      child: Container(
      height: 3,
      width: 80,
      decoration: BoxDecoration(
      color: Colors.grey,
      borderRadius: BorderRadius.circular(12),
      ),
      ),
      ),

      Padding(
      padding: const EdgeInsets.symmetric(vertical: 11.0),
      child: Center(
        child: Text(
      "Product  Feedback",
      style: GoogleFonts.roboto(
      fontSize: 17,
      color: Colors.black,
      fontWeight: FontWeight.w700,
      ),
      ),
      ),
      ),

      Row(
      mainAxisAlignment:
      MainAxisAlignment
          .spaceBetween,
      children: [
      Text(
      'Equipment Name',style: CommonStyles.requestTextStyle(),),
      Text(widget.data['equipment']??
      '- -'),

      ],
      ),

      SizedBox(height: height*0.009),

      Row(
      mainAxisAlignment:
      MainAxisAlignment
          .spaceBetween,
      children: [
      Text(
      'Service Number',style: CommonStyles.requestTextStyle(),),
      Text(widget.data['serial_no']??
          '- -'),
      ],
      ),
      SizedBox(height: height*0.009),

      Row(
      mainAxisAlignment:
      MainAxisAlignment
          .spaceBetween,
      children: [
      Text(
      'Purchased Date',style: CommonStyles.requestTextStyle(),),
      Text('${widget.data['Date_of_installation']??'- -'}'),
      ],
      ),
      SizedBox(height: height*0.015),

      Container(
      width: width,
      height: height*0.15,
      padding: EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
      border: Border.all(color: Colors.grey),
      borderRadius: BorderRadius.circular(25),
      ),
      child: TextField(
      controller: _feedbackController,
      style: TextStyle(
      fontSize: height * 0.02,
      color: Colors.black,
      ),
      decoration: InputDecoration(
      border: InputBorder.none,
      hintText: 'Feedback',
      hintStyle: TextStyle(
      color: AppColors.container,
      fontSize:
      Get.height * 0.018,
      fontWeight: FontWeight.w500,
      ),
      //  padding: EdgeInsets.all(12),
      ),

      ),
      ),
      SizedBox(height: height*0.015),
        Center(
          child: RatingStars(
            value: value,
            onValueChanged: (v) {
              //
              setState(() {
                value = v;
              });
            },
            starBuilder: (index, color) => Icon(
              Icons.star,
              color: color,
            ),
            starCount: 5,
            starSize: 40,
           // valueLabelColor: const Color(0xff9b9b9b),
           //  valueLabelTextStyle: const TextStyle(
           //      color: Colors.white,
           //      fontWeight: FontWeight.w400,
           //      fontStyle: FontStyle.normal,
           //      fontSize: 12.0),
          //  valueLabelRadius: 10,
            maxValue: 5,
            starSpacing: 2,
            maxValueVisibility: false,
            valueLabelVisibility: false,
            animationDuration: Duration(milliseconds: 1000),
            // valueLabelPadding: const EdgeInsets.symmetric(vertical: 1, horizontal: 8),
            // valueLabelMargin: const EdgeInsets.only(right: 8),

             starOffColor: const Color(0xFFCCCCCC),
            starColor: Color(0xffFEB602),

          ),
        ),
      Container(
      height: 90,
      decoration: const BoxDecoration(
      color: Colors.white,
      ),

      child: Center(
      child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0.0),
      child: ButtonBS(
      title: 'Submit',
      textColor: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      width: width * 0.8,
      height: height * 0.055,
      // width: width * 0.39,
      // height: height * 0.04,
      padding: 5.0,
      backgroundColor: AppColors.primary,
      borderRadius: 25,
      // suffixIcon: Icons.arrow_forward_ios,
      // suffixIconColor: Colors.white,
      // suffixIconSize: 18,
      // prefixIconSize: 0,
      // separateSuffixIcon: 5,
      onPressed: () async {
      Navigator.pop(context);
      },
      ),
      ),
      ),
      ),

      ] ),
      ),
      ),
      );
    }
}

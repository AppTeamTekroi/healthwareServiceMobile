import 'package:flutter/material.dart';
import 'package:flutter_rating_stars/flutter_rating_stars.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/controller/service_controller.dart';
import 'package:healthware/ui/color/appColor.dart';

import '../../ui/Buttons/button.dart';
import '../../ui/hw_safe.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import 'package:get/get.dart';
class FeedbackSurvey extends StatefulWidget {
  final dynamic data;


  const FeedbackSurvey({Key? key, this.data}) : super(key: key);
  @override

  State<FeedbackSurvey> createState() => _FeedbackSurveyState();

}

class _FeedbackSurveyState extends State<FeedbackSurvey> {
  ServiceController serviceController = Get.put(ServiceController());
  final PageController _pageController = PageController();
  TextEditingController _remarksController = TextEditingController();
  double _feedbackValue = 7.0;
  final List<String> emojis = ["😡", "😟", "😐", "🙂", "😁"];
  double value = 3;

  Color? yesButtonColor;
  Color? yesButtonColor2;
  Color? noButtonColor;
  Color? noButtonColor2;

  String? feedbackvalue1;

  String? feedbackvalue2;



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
      return HwSafeBottom(
        child: Container(
        width: width,
        height: height * 0.45,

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
                      "Service  Feedback",
                      style: GoogleFonts.roboto(
                        fontSize: 17,
                        color: Colors.black,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                // Row(
                //   mainAxisAlignment:
                //   MainAxisAlignment
                //       .spaceBetween,
                //   children: [
                //     Text(
                //       'Service Engineer',style: CommonStyles.requestTextStyle(),),
                //     Text(widget.data['engineer_name']??
                //         '- -'),
                //
                //   ],
                // ),
                //
                // SizedBox(height: height*0.009),


               // SizedBox(height: height*0.015),
                      SizedBox(
                        height: height * 0.3,

                        width: width,
                        child:
                        PageView(
                          controller: _pageController,
                          children: [
                            buildFeedbackPage(),
                            buildYesNoPage(),
                            buildEngineerRatingPage(),
                            buildYesNoPage2(),
                            BuilddescriptionPage(),
                          ],
                        ),
                      ),
                      Container(
                        height: 50,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                        ),
                        child: Center(
                          child: Padding(
                            padding:
                            const EdgeInsets.symmetric(horizontal: 0.0),
                            child: ButtonBS(
                              title: 'FeedBack',
                              textColor: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              width: Get.width * 0.8,
                              height: Get.height * 0.055,
                              // width: width * 0.39,
                              // height: height * 0.04,
                              padding: 5.0,
                              backgroundColor: (feedbackvalue1 != null && feedbackvalue2 !=null)?AppColors.primary:AppColors.container,
                              borderRadius: 25,
                              // suffixIcon: Icons.arrow_forward_ios,
                              // suffixIconColor: Colors.white,
                              // suffixIconSize: 18,
                              // prefixIconSize: 0,
                              // separateSuffixIcon: 5,
                              onPressed: () async {
                                if(feedbackvalue1 == null && feedbackvalue2 ==null)
                                  {}else{

                                  final body =
                                {
                                  "service_request_id": widget.data['serviceRequestId'],
                                  "service_rating": _feedbackValue.toInt(),
                                  "explained_properly": feedbackvalue1,
                                  "same_engineer_acceptance": value,
                                  "impact_on_patient_care":feedbackvalue2,
                                  "suggestions": _remarksController.text
                                };
                                print(body);
                                try {
                                  serviceController.isLoading4.value == true;
                                  LoadingOverlay.show('Updating your feedback');
                                  final response =
                                  await serviceController.feedbackServiceRequest(
                                    context,
                                    body,
                                  );
                                  if (response.isNotEmpty) {
                                    if (response['success'] == true) {
                                      serviceController.isLoading4.value == false;
                                      LoadingOverlay.hide();
                                      Get.back();
                                      CommonStyles.showSnackbar(status: response['success'], message: response['message']);
                                      serviceController.serviceList(context);
                                      final sid = widget.data['serviceRequestId'] ?? widget.data['id'];
                                      final id = sid is int ? sid : int.tryParse('${sid ?? ''}');
                                      if (id != null) {
                                        await serviceController.getfeedback(context, id);
                                      }
                                    } else {
                                      Get.back();

                                      CommonStyles.showSnackbar(status: response['success'], message: response['message'] ??  "Something went wrong");
                                      serviceController.isLoading4.value == false;
                                      LoadingOverlay.hide();
                                    }
                                  } else {
                                    Get.back();

                                    CommonStyles.showSnackbar(status: false, message:   "Something went wrong");
                                    serviceController.isLoading4.value == false;
                                    LoadingOverlay.hide();
                                  }
                                } catch (e) {
                                  Get.back();

                                  CommonStyles.showSnackbar(status: false, message:   "Something went wrong");
                                  serviceController.isLoading4.value == false;
                                  LoadingOverlay.hide();
                                  serviceController.isLoading4.value == false;
                                  LoadingOverlay.hide();
                                }
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ] ),
        ),
      ),
      ),
    );
  }

  /// Satisfaction Rating Page
  Widget buildFeedbackPage() {
    final h = MediaQuery.of(context).size.height;
    return Row(
      children: [
        SizedBox(width: 15,),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "On a scale of 1-10, how satisfied are you with the repair service provided?",
                textAlign: TextAlign.center,
                style: questionTextStyle(),
              ),
              SizedBox(height: 10),

              /// Animated Emoji Display
              AnimatedSwitcher(
                duration: Duration(milliseconds: 300),
                transitionBuilder: (child, animation) {
                  return ScaleTransition(scale: animation, child: child);
                },
                child: Text(
                  getEmoji(_feedbackValue),
                  key: ValueKey(getEmoji(_feedbackValue)),
                  style: TextStyle(fontSize: 50),
                ),
              ),
              SizedBox(height: h*0.01),

              /// Slider
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackShape: GradientTrackShape(),
                  inactiveTrackColor: Colors.grey,
                  thumbColor: getSliderColor(_feedbackValue),
                  overlayColor: getSliderColor(_feedbackValue).withOpacity(0.2),
                  valueIndicatorColor: getSliderColor(_feedbackValue),
                  valueIndicatorTextStyle: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                child: Slider(
                  value: _feedbackValue,
                  min: 1,
                  max: 10,
                  divisions: 9,
                  label: _feedbackValue.toInt().toString(),
                  onChanged: (value) {
                    setState(() {
                      _feedbackValue = value.clamp(1.0, 10.0);
                    });
                  },

                ),
              ),


            ],
          ),
        ),
        pagebuttonStyle(context, 0), // Back button

      ],
    );
  }

  /// Yes/No Question Page
  Widget buildYesNoPage() {
    return Row(
      children: [
        pagebuttonStyle(context, 1), // Back button

        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15.0),
                child: Text(
                  "Was the cause of equipment failure adequately explained to you?",
                  textAlign: TextAlign.center,
                  style: questionTextStyle(),
                ),
              ),
              SizedBox(height: 30),

              /// Yes/No Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center, // Center the buttons
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: yesButtonColor ?? Colors.grey[300],
                    ),
                    onPressed: () {
                      setState(() {
                        yesButtonColor = Colors.green;
                        noButtonColor = Colors.grey[300];
                        feedbackvalue1 = 'Y';
                      });
                    },
                    child: Text(
                      "Yes",
                      style: TextStyle(
                        color: yesButtonColor == Colors.green ? Colors.white : Colors.black,

                      ),
                    ),
                  ),
                  SizedBox(width: 20), // Adjusted space between buttons
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: noButtonColor ?? Colors.grey[300],
                    ),
                    onPressed: () {
                      setState(() {
                        noButtonColor = Colors.red;
                        yesButtonColor = Colors.grey[300];
                        feedbackvalue1 = 'N';
                      });
                    },
                    child: Text(
                      "No",
                      style: TextStyle(
                        color: noButtonColor == Colors.red ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 40), // Increased spacing before navigation buttons

              /// Back & Next Buttons

            ],
          ),
        ),
        pagebuttonStyle(context, 0), // Back button

      ],
    );
  }


  /// Engineer Preference Page (Rating Meter)
  Widget buildEngineerRatingPage() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        /// Left Arrow (Back Button)
        pagebuttonStyle(context, 1), // Pass 0 for "Back"

        /// Middle Content (Text & Rating Stars)
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15.0),
                child: Text(
                  "How likely are you to request the same engineer for future service needs?",
                  textAlign: TextAlign.center,
                  style: questionTextStyle(),
                ),
              ),
              SizedBox(height: 30),

              /// Rating Stars
              RatingStars(
                value: value,
                onValueChanged: (v) {
                  setState(() {
                    value = v;
                  });
                },
                starBuilder: (index, color) => Icon(
                  Icons.star,
                  color: color,
                  size: 40, // Increased star size
                ),
                starCount: 5,
                starSize: 40, // Increased from 60 to 70
                maxValue: 5,
                starSpacing: 0, // Decreased spacing to zero
                maxValueVisibility: false,
                valueLabelVisibility: false,
                animationDuration: Duration(milliseconds: 1000),
                starOffColor: const Color(0xFFCCCCCC),
                starColor: Color(0xffFEB602),
              ),

            ],
          ),
        ),

        /// Right Arrow (Next Button)
        pagebuttonStyle(context, 0), // Pass 1 for "Next"
      ],
    );
  }


  Widget buildYesNoPage2() {
    return Row(
      children: [
        pagebuttonStyle(context, 1), // Back button

        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "Was the cause of equipment failure adequately explained to you?",
                textAlign: TextAlign.center,
                style: questionTextStyle(),
              ),
              SizedBox(height: 30),

              /// Yes/No Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: yesButtonColor2 ?? Colors.grey[300],
                    ),
                    onPressed: () {
                      setState(() {
                        yesButtonColor2 = Colors.green;
                        noButtonColor2 = Colors.grey[300];
                        feedbackvalue2 = 'Y';

                      });
                    },
                    child: Text(
                      "Yes",
                      style: TextStyle(
                        color: yesButtonColor2 == Colors.green ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: noButtonColor2 ?? Colors.grey[300],
                    ),
                    onPressed: () {
                      setState(() {
                        noButtonColor2 = Colors.red;
                        yesButtonColor2 = Colors.grey[300];
                        feedbackvalue2 = 'N';

                      });
                    },
                    child: Text(
                      "No",
                      style: TextStyle(
                        color: noButtonColor2 == Colors.red ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                ],
              ),

            ],
          ),
        ),
        pagebuttonStyle(context, 0), // Back button

      ],
    );
  }

  Widget BuilddescriptionPage() {

    return Expanded(
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "Any specific suggetions to improve the service quality (Open field)",
                textAlign: TextAlign.center,
                style: questionTextStyle(),
              ),

              SizedBox(height: 15), // Space between text and TextField
              Container(
                width: Get.width ,
                height: Get.height * 0.12,
                padding: EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  maxLines: 4, // Allows multi-line input

                  controller: _remarksController,
                  style: TextStyle(
                    fontSize: Get.height * 0.02,
                    color: Colors.black,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'response',
                    hintStyle: TextStyle(
                      color: AppColors.text,
                      fontSize: Get.height * 0.018,
                      fontWeight: FontWeight.w500,
                    ),
                    //  padding: EdgeInsets.all(12),
                  ),
                ),
              ),


            ]
        )
    );
  }

  /// Style for Questions
  TextStyle questionTextStyle() {
    return GoogleFonts.roboto(
        color:  AppColors.primary,
        //Colors.text,
        fontSize: 15,
        fontWeight:  FontWeight.w400
    );

    //   TextStyle(
    //   fontSize: 17,
    //   fontWeight: FontWeight.bold,
    //   color: Colors.black87,
    //   height: 1.5,
    // );
  }

  Widget pagebuttonStyle(BuildContext context,int goto) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    return GestureDetector(
      onTap: () {
        if (goto == 0) {
          _pageController.nextPage(
            duration: Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        } else {
          _pageController.previousPage(
            duration: Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        }
      },
      child: CircleAvatar(
        radius: 20, // Adjust size
        backgroundColor: Colors.grey.shade200, // Background color
        child:  Icon(goto == 0 ? Icons.arrow_forward_ios_outlined:Icons.arrow_back_ios_new_outlined,size: 15,
        ),




      ),
    );



  }





  /// Get color based on slider value
  Color getSliderColor(double value) {
    if (value >= 1 && value <= 2) return Colors.red;
    if (value >= 3 && value <= 4) return Colors.yellow;
    return Colors.green;
  }

  /// Get emoji based on rating
  String getEmoji(double value) {
    int index = ((value - 1) / 2).floor();
    return emojis[index];
  }


}

/// Custom Track Shape for Gradient
class GradientTrackShape extends RoundedRectSliderTrackShape {
  @override
  void paint(
      PaintingContext context,
      Offset offset, {
        required RenderBox parentBox,
        required SliderThemeData sliderTheme,
        required Animation<double> enableAnimation,
        required TextDirection textDirection,
        required Offset thumbCenter,
        bool isEnabled = false,
        bool isDiscrete = false,
        Offset? secondaryOffset,
        double additionalActiveTrackHeight = 0,
      }) {
    final Rect trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );

    final Paint paint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.red, Colors.yellow, Colors.green],
        stops: [0.0, 0.5, 1.0],
      ).createShader(trackRect);

    context.canvas.drawRRect(
      RRect.fromRectAndRadius(trackRect, Radius.circular(4.0)),
      paint,
    );
  }
}
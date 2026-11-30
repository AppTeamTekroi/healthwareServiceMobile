import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl_phone_field/intl_phone_field.dart';

import '../../../../ui/color/appColor.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../controller/equipment_controller.dart';

class ProfileWidget extends StatefulWidget {
  final String? name;
  final String? email;
  final String? mobile;

  const ProfileWidget({
    super.key,
    this.name,
    this.email,
    this.mobile,
  });

  @override
  State<ProfileWidget> createState() => _AddAddressWidgetState();
}

class _AddAddressWidgetState extends State<ProfileWidget> {

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();



  @override
  void initState() {
    super.initState();
    final name = widget.name;
    final email = widget.email;
    if (name != null && name != '--') {
      _nameController.text = name;
    }
    if (email != null && email != '--') {
      _emailController.text = email;
    }
  }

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
                    "Edit/Update Profile",
                    style: GoogleFonts.roboto(
                      fontSize: 17,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              SizedBox(height: height*0.015),

              Container(
                width: width,
                height:  height *0.055,
                padding: EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _nameController,
                  style: TextStyle(
                    fontSize: height * 0.02,
                    color: Colors.black,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'name',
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

              Container(
                width: width,
                height:  height *0.055,
                padding: EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _emailController,
                  style: TextStyle(
                    fontSize: height * 0.02,
                    color: Colors.black,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'email',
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

              Container(
                // height: height * 0.06,
                //  width: width * 0.85,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border:
                  Border.all(color: Colors.grey),
                ),
                child: IntlPhoneField(
                  initialValue: (widget.mobile != null &&
                          widget.mobile != '--' &&
                          widget.mobile!.isNotEmpty)
                      ? widget.mobile
                      : null,
                  onCountryChanged: (val) {
                    // cc.dial_code.value = val.dialCode;
                  },
                  showDropdownIcon: false,
                  showCountryFlag: false, // Hides the country code

                  disableLengthCheck: true,
                  flagsButtonPadding: const EdgeInsets.all(8),
                  dropdownIconPosition: IconPosition.trailing,
                  decoration: InputDecoration(
                    // contentPadding:
                    // const EdgeInsets.only(left: 12, top: 7),
                    contentPadding: EdgeInsets.symmetric(
                        vertical: 12, horizontal: 12),

                    hintText: ' Mobile Number',
                    hintStyle: TextStyle(
                        fontWeight: FontWeight.normal,
                        fontSize: 16,
                        color: Colors.grey.shade400),
                    border: OutlineInputBorder(
                      borderSide: BorderSide.none,
                    ),
                  ),
                  initialCountryCode: 'IN',
                  onChanged: (phone) {
                    //  loginController.UserName.value = phone.number; // Get full number

                  },
                ),
              ),



              SizedBox(height: height*0.015),
              //  (isNotToday != true) ?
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
                        // final body = {
                        //   // "customerId": widget.data['customerId'],
                        //   // "bp_code": widget.data['bp_code'],
                        //   // "equipmentId":widget.data['id'],
                        //   "service_type": requestType,
                        //
                        //   "priority": selectedValue ?? serviceTypes[1],
                        //   "service_date":  _dateController.text,
                        //   // "AMC": 0,
                        //   "remarks":  _remarksController.text,
                        // };
                        //
                        // print(body);
                        // await equipmentController.storeServiceRequest(context,body,);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ),
              )
              //   :Text('Kindly Book your Service At Service Screen')
            ],
          ),
        ),
      ),
    );
  }
}

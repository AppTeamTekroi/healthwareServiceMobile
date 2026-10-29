import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl_phone_field/intl_phone_field.dart';

import '../../../../ui/color/appColor.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../controller/equipment_controller.dart';

class ContactWidget extends StatefulWidget {
  final bool fromEquipment;
  final bool newService;
  final int customerId;
  const ContactWidget({Key? key, this.newService = false , this.fromEquipment = false, required this.customerId}) : super(key: key);

  @override
  State<ContactWidget> createState() => _AddAddressWidgetState();
}

class _AddAddressWidgetState extends State<ContactWidget> {
  var cc;
  // List<String> request_drop = <String>[
  //   'Select Service Type',
  //   'Book a Service',
  //   'PMS',
  //   'Enquiry',
  // ];
  final EquipmentController equipmentController = Get.find<EquipmentController>(); // ✅ Use Get.find()

  Map<String, String> request_drop = {
    "1": "Book a Service",
    "2": "PMS",
    "3": "Enquiry",
  };
  String? requestType;
  String? selectedValue;
  String? equipmentId;
  final List<String> serviceTypes = ['Priority', 'Medium'];
  final TextEditingController _dateController = TextEditingController();

  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();


 //  @override
 //  void initState() {
 //    super.initState();
 // //   _check();
 //    _fetch();
 //
 //  }
 //  Future<void> _fetch()async{
 //    await dc.addressList(context);
 //    await dc.contactList(context);
 //
 //  }
  // bool? isNotToday;
  //
  //
  //
  // bool isSameDate(DateTime date1, DateTime date2) {
  //   return date1.year == date2.year && date1.month == date2.month && date1.day == date2.day;
  // }
  //
  // void _check() {
    // DateTime? contractEndDate = widget.data['contract_end_date'] != null
    //     ? DateTime.tryParse(widget.data['contract_end_date'])
    //     : null;
    //
    // DateTime? expiryOfWarranty = widget.data['expiry_of_warranty'] != null
    //     ? DateTime.tryParse(widget.data['expiry_of_warranty'])
    //     : null;
    //
    // bool newIsNotToday = (contractEndDate != null &&
    //     !isSameDate(contractEndDate, DateTime.now())) ||
    //     (expiryOfWarranty != null &&
    //         !isSameDate(expiryOfWarranty, DateTime.now()));
    //
    // setState(() {
    //   isNotToday = newIsNotToday; // Ensure UI updates
    // });
 // }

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
      height: height * 0.6,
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
                    "Add Contact",
                    style: GoogleFonts.roboto(
                      fontSize: 17,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              CommonWidget(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    icon: Icon(Icons.keyboard_arrow_down_outlined),
                    value: equipmentId,
                    hint: Text('Equipment'),
                    onChanged: (String? newValue) {
                      setState(() {
                        equipmentId = newValue;

                        print(equipmentId);

                      });
                    },
                    items: equipmentController.filteredList.map((entry) {
                      return DropdownMenuItem<String>(
                        value: entry['id'].toString(),
                        child: Text( entry['equipment'].toString(),

                          style: GoogleFonts.roboto(
                              color:  Colors.black
                          ),),
                      );
                    }).toList(),
                  ),
                ),
              ),





             // SizedBox(height: height*0.009),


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

              Container(
                width: width,
                height:  height *0.095,
                padding: EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _remarksController,
                  style: TextStyle(
                    fontSize: height * 0.02,
                    color: Colors.black,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'comments',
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
                        final body = {
                          // "customerId": widget.data['customerId'],
                          // "bp_code": widget.data['bp_code'],
                          // "equipmentId":widget.data['id'],
                          "service_type": requestType,

                          "priority": selectedValue ?? serviceTypes[1],
                          "service_date":  _dateController.text,
                          // "AMC": 0,
                          "remarks":  _remarksController.text,
                        };

                        print(body);
                      //  await equipmentController.storeServiceRequest(context,body,);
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

import 'dart:io';
import 'package:path/path.dart' as path;
// import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
// import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import 'package:healthware/customerFeatures/controller/service_controller.dart';
import 'package:image_picker/image_picker.dart';

import '../../ui/Buttons/button.dart';
import '../../ui/ResponseDialogBox.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../Engcontroller/enginnerService_controller.dart';
// import 'package:geocoding/geocoding.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:image/image.dart' as img;

class SpareRequest extends StatefulWidget {
  final int serviceId;
  final dynamic data;

  const SpareRequest({Key? key, required this.serviceId, this.data})
      : super(key: key);

  @override
  State<SpareRequest> createState() => _ViewRequestState();
}

bool isLoading = false;

class _ViewRequestState extends State<SpareRequest> {
  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  EnginnerSpareController spareController = Get.put(EnginnerSpareController());
  final TextEditingController _remarksController = TextEditingController();
  final Map<String, TextEditingController> _defectiveController = {};
  final Map<String, TextEditingController> _qtyController = {};
  final Map<String, TextEditingController> _reasonController = {};

  Widget _spareField({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    int minLines = 1,
    int maxLines = 1,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(10),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        minLines: minLines,
        maxLines: maxLines,
        style: const TextStyle(fontSize: 14, color: Colors.black),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          hintText: hint,
          hintStyle: TextStyle(
            color: AppColors.container,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  void _applySpareSelection(List<Map<String, dynamic>> selected) {
    setState(() {
      selectedSpareIds =
          selected.map((e) => e['id'].toString()).toList();
      // Drop image / defective / quantity / reason entries for de-selected items.
      spareImages.removeWhere(
          (key, _) => !selectedSpareIds.contains(key.toString()));
      _defectiveController
          .removeWhere((key, _) => !selectedSpareIds.contains(key));
      _qtyController
          .removeWhere((key, _) => !selectedSpareIds.contains(key));
      _reasonController
          .removeWhere((key, _) => !selectedSpareIds.contains(key));
    });
  }

  Future<void> _fetchData() async {
    await spareController.SpareList(
      context,
    );

    // if (serviceController1.workFlow.isNotEmpty) {
    //   final lastStatus = serviceController1.workFlow.last['track_status'];
    //   if (trackStatus.value != lastStatus) {
    //     trackStatus.value = lastStatus;
    //   }
    // }
  }

  // String? SpareId;
  final ImagePicker _imagePicker = ImagePicker();

  List<String> selectedSpareIds = [];
  Map<int, List<File?>> spareImages = {};

  Future<void> _pickImageForSpare(int spareId) async {
    await showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Wrap(
          children: [
            ListTile(
              leading: Icon(Icons.photo),
              title: Text('Pick Image from Gallery'),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await _imagePicker.pickImage(
                  source: ImageSource.gallery,
                  imageQuality: 70,
                );
                if (image != null) {
                  File compressed = await _compressImage(File(image.path));
                  setState(() {
                    spareImages.putIfAbsent(spareId, () => []);

                    spareImages[spareId]!.add(compressed);
                  });
                }
              },
            ),
            ListTile(
              leading: Icon(Icons.camera_alt),
              title: Text('Take Photo'),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await _imagePicker.pickImage(
                  source: ImageSource.camera,
                  imageQuality: 70,
                );
                if (image != null) {
                  File compressed = await _compressImage(File(image.path));
                  setState(() {
                    spareImages.putIfAbsent(spareId, () => []);

                    spareImages[spareId]!.add(compressed);
                  });
                }
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    return Container(
        width: width,
        height: height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
          ),
        ),
        child: Padding(
            padding: const EdgeInsets.only(left: 20.0, right: 20.0, bottom: 35),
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
                            "Spare Request",
                            style: GoogleFonts.roboto(
                              fontSize: 17,
                              color: Colors.black,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Equipment Name',
                            style: CommonStyles.requestTextStyle(),
                          ),
                          Text((widget.data['equipment_name'] ?? '- -')),
                        ],
                      ),
                      SizedBox(height: height * 0.009),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Service Number',
                            style: CommonStyles.requestTextStyle(),
                          ),
                          Text((widget.data['serial_no'] ?? '- -')),
                        ],
                      ),
                      SizedBox(height: height * 0.009),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Purchased Date',
                            style: CommonStyles.requestTextStyle(),
                          ),
                          Text(widget.data['Date_of_installation'] ?? '- -')
                        ],
                      ),
                      SizedBox(height: height * 0.009),
                      if (widget.data['warranty_status'] == 1)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Warranty Till',
                              style: CommonStyles.requestTextStyle(),
                            ),
                            Text((widget.data['expiry_of_warranty'] ?? '- -')),
                          ],
                        ),
                      if (widget.data['contract_status'] == 1 &&
                          widget.data['warranty_status'] == 0)
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: height * 0.009),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    widget.data['type_of_contract'],
                                    style: CommonStyles.requestTextStyle(),
                                  ),
                                  Container(
                                    height: 10,
                                    child: Switch(
                                      value: true,
                                      onChanged: (bool value) {
                                        // Handle toggle action here
                                      },
                                      activeColor: AppColors.primary,
                                      inactiveThumbColor: Colors.red.shade100,
                                      activeTrackColor: Color(0xFFEFF1F3),
                                      inactiveTrackColor: Color(0xFFEFF1F3),
                                    ),
                                  )
                                ],
                              ),
                            ]),
                      // ── Spare parts multi-select ──
                      Padding(
                        padding:
                            const EdgeInsets.only(top: 16.0, bottom: 8.0),
                        child: Text(
                          'Spare Parts',
                          style: CommonStyles.requestTextStyle(),
                        ),
                      ),
                      Obx(() {
                        if (spareController.isLoading.value) {
                          return Container(
                            height: 56,
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: const Text('Loading spare parts…'),
                          );
                        }
                        final items = spareController.spareList
                            .cast<Map<String, dynamic>>()
                            .toList();
                        return DropdownSearch<Map<String, dynamic>>.multiSelection(
                          items: (filter, _) => items,
                          selectedItems: items
                              .where((item) => selectedSpareIds
                                  .contains(item['id'].toString()))
                              .toList(),
                          itemAsString: (item) =>
                              "${item['item'] ?? ''} - ${item['item_code'] ?? ''}",
                          compareFn: (a, b) => a['id'] == b['id'],
                          popupProps: MultiSelectionPopupProps.menu(
                            showSearchBox: true,
                            showSelectedItems: true,
                            constraints: const BoxConstraints(maxHeight: 420),
                            searchFieldProps: const TextFieldProps(
                              decoration: InputDecoration(
                                hintText: 'Search spare part',
                                prefixIcon: Icon(Icons.search),
                                border: OutlineInputBorder(),
                              ),
                            ),
                            itemBuilder:
                                (context, item, isDisabled, isSelected) {
                              return ListTile(
                                tileColor: isSelected
                                    ? Colors.grey.shade100
                                    : null,
                                title: Text(
                                  "${item['item'] ?? '--'} - ${item['item_code'] ?? '--'}",
                                  style: GoogleFonts.roboto(
                                    color: Colors.black,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              );
                            },
                            // Commit on every checkbox tap — no DONE button.
                            validationBuilder: (_, __) =>
                                const SizedBox.shrink(),
                            onItemAdded: (selected, added) =>
                                _applySpareSelection(selected),
                            onItemRemoved: (selected, removed) =>
                                _applySpareSelection(selected),
                          ),
                          dropdownBuilder: (context, selectedItems) {
                            if (selectedItems.isEmpty) {
                              return Text(
                                'Select Spare Parts',
                                style: GoogleFonts.roboto(
                                  color: AppColors.container,
                                  fontSize: 14,
                                ),
                              );
                            }
                            return SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: selectedItems
                                    .map((item) => Padding(
                                          padding: const EdgeInsets.only(
                                              right: 6.0),
                                          child: Chip(
                                            label: Text(
                                                "${item['item'] ?? '--'}"),
                                            deleteIcon:
                                                const Icon(Icons.close, size: 16),
                                            onDeleted: () {
                                              setState(() {
                                                final id = item['id'].toString();
                                                selectedSpareIds.remove(id);
                                                final intId =
                                                    int.tryParse(id) ?? -1;
                                                spareImages.remove(intId);
                                                _defectiveController
                                                    .remove(id);
                                              });
                                            },
                                          ),
                                        ))
                                    .toList(),
                              ),
                            );
                          },
                          decoratorProps: DropDownDecoratorProps(
                            decoration: InputDecoration(
                              hintText: 'Select Spare Parts',
                              hintStyle: GoogleFonts.roboto(
                                color: AppColors.container,
                                fontSize: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    const BorderSide(color: Colors.grey),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    const BorderSide(color: Colors.grey),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: AppColors.primary),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                            ),
                          ),
                          onSelected: _applySpareSelection,
                        );
                      }),

                      if (selectedSpareIds.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: selectedSpareIds.map((id) {
                            final item = spareController.spareList.firstWhere(
                              (e) => e['id'].toString() == id,
                              orElse: () => {},
                            );
                            int? matchid = int.tryParse(id) ?? 0;
                            final List<File?> imageList = spareImages[matchid] ?? [];


                            _defectiveController.putIfAbsent(
                                id, () => TextEditingController());
                            _qtyController.putIfAbsent(
                                id, () => TextEditingController(text: '1'));
                            _reasonController.putIfAbsent(
                                id, () => TextEditingController());

                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10.0),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "${item['item'] ?? '--'} - ${item['item_code'] ?? '--'}",
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 10),
                                    // Quantity + Defective SO No row
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          width: width * 0.22,
                                          child: _spareField(
                                            controller: _qtyController[id]!,
                                            hint: 'Qty *',
                                            keyboardType:
                                                TextInputType.number,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _spareField(
                                            controller:
                                                _defectiveController[id]!,
                                            hint: 'Defective Part SO. No',
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    // Reason / Remarks
                                    _spareField(
                                      controller: _reasonController[id]!,
                                      hint: 'Reason / Remarks',
                                      minLines: 2,
                                      maxLines: 3,
                                    ),
                                    const SizedBox(height: 8),
                                    // Images row
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (imageList.length < 2)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                right: 8.0),
                                            child: OutlinedButton.icon(
                                              onPressed: () =>
                                                  _pickImageForSpare(matchid),
                                              icon: const Icon(
                                                  Icons.file_upload, size: 18),
                                              label: const Text(
                                                  'Add attachment'),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    AppColors.primary,
                                                side: BorderSide(
                                                    color: AppColors.primary),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                              ),
                                            ),
                                          ),
                                        if (imageList.isNotEmpty)
                                          Expanded(
                                            child: Wrap(
                                              spacing: 6,
                                              runSpacing: 6,
                                              children:
                                                  imageList.map((image) {
                                                return Stack(
                                                  alignment: Alignment.topRight,
                                                  children: [
                                                    ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              4),
                                                      child: Image.file(
                                                        image!,
                                                        height: 60,
                                                        width: 60,
                                                        fit: BoxFit.cover,
                                                      ),
                                                    ),
                                                    GestureDetector(
                                                      onTap: () {
                                                        setState(() {
                                                          spareImages[matchid]!
                                                              .remove(image);
                                                          if (spareImages[
                                                                  matchid]!
                                                              .isEmpty) {
                                                            spareImages.remove(
                                                                matchid);
                                                          }
                                                        });
                                                      },
                                                      child: Container(
                                                        decoration:
                                                            BoxDecoration(
                                                          shape: BoxShape.circle,
                                                          color: Colors.black
                                                              .withOpacity(0.5),
                                                        ),
                                                        child: const Icon(
                                                          Icons.close,
                                                          color: Colors.white,
                                                          size: 16,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                      //  if (filePicked)
                      // Column(
                      //   crossAxisAlignment: CrossAxisAlignment.start,
                      //   children: selectedFile.map((file) => Padding(
                      //     padding: const EdgeInsets.symmetric(vertical: 1.0),
                      //     child: Row(
                      //       children: [
                      //         IconButton(onPressed: (){
                      //
                      //           setState(() {
                      //             selectedFile.remove(file);
                      //             if (selectedFile.isEmpty) {
                      //               filePicked = false;
                      //             }
                      //           });
                      //
                      //         }, icon: Icon(Icons.close,size: 17,)),
                      //         Expanded(
                      //           child: Text(path.basename(file.path),maxLines: 1,overflow: TextOverflow.fade,),
                      //         ),
                      //       ],
                      //     ),
                      //   )).toList(),
                      // ),
                      Container(
                        height: 90,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                        ),
                        child: Center(
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 0.0),
                            child: ButtonBS(
                              title: 'Submit',
                              textColor: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              width: width * 0.8,
                              height: height * 0.055,
                              padding: 5.0,
                              backgroundColor: AppColors.primary,
                              borderRadius: 25,
                              onPressed: () async {
                                if (selectedSpareIds.isEmpty) {
                                  CommonStyles.showSnackbar(
                                      status: false,
                                      message:
                                          'Please select at least one spare part');
                                  return;
                                }
                                if (widget.data['Region'] == null) {
                                  CommonStyles.showSnackbar(
                                      status: false,
                                      message:
                                      'Region not fetch for equipment');
                                  return;
                                }

                                // Validate quantity for every picked spare.
                                final missingQty = selectedSpareIds.where((id) {
                                  final raw =
                                      _qtyController[id]?.text.trim() ?? '';
                                  final n = int.tryParse(raw);
                                  return n == null || n <= 0;
                                }).toList();
                                if (missingQty.isNotEmpty) {
                                  CommonStyles.showSnackbar(
                                      status: false,
                                      message:
                                          'Enter a valid quantity for every selected spare');
                                  return;
                                }
                                final Map<String, String> serialNumbers = {
                                  for (var id in selectedSpareIds)
                                    id: _defectiveController[id]?.text ?? ''
                                };
                                final Map<String, String> quantities = {
                                  for (var id in selectedSpareIds)
                                    id: _qtyController[id]?.text.trim() ?? ''
                                };
                                final Map<String, String> reasons = {
                                  for (var id in selectedSpareIds)
                                    id: _reasonController[id]?.text.trim() ?? ''
                                };
                                final body = {
                                  'service_id': widget.serviceId,
                                  'spare_id': selectedSpareIds,
                                  'remark': reasons,
                                  'equipmentId': widget.data['equipmentId'],
                                  'defective_sr_no': serialNumbers,
                                  'quantity': quantities,
                                  'reason': reasons,
                                  'region': widget.data['Region']
                                };

                                print(body);

                                try {
                                  spareController.isLoading3.value == true;
                                  LoadingOverlay.show('Requesting for Spare');
                                  final response =
                                      await spareController.StoreSpareRequest(
                                          context, body, spareImages);
                                  if (response.isNotEmpty) {
                                    if (response['success'] == true) {
                                      spareController.isLoading3.value == false;
                                      LoadingOverlay.hide();
                                      Get.back();
                                      CommonStyles.showSnackbar(
                                          status: response['success'],
                                          message: response['message']);
                                      // spareController.StoreSpareRequest(context,body,file);
                                    } else {
                                      Get.back();

                                      CommonStyles.showSnackbar(
                                          status: response['success'],
                                          message: response['message'] ??
                                              "Something went wrong");
                                      spareController.isLoading3.value == false;
                                      LoadingOverlay.hide();
                                    }
                                  } else {
                                    Get.back();

                                    CommonStyles.showSnackbar(
                                        status: false,
                                        message: "Something went wrong");
                                    spareController.isLoading3.value == false;
                                    LoadingOverlay.hide();
                                  }
                                } catch (e) {
                                  Get.back();

                                  CommonStyles.showSnackbar(
                                      status: false,
                                      message: "Something went wrong");
                                  spareController.isLoading3.value == false;
                                  LoadingOverlay.hide();
                                  spareController.isLoading3.value == false;
                                  LoadingOverlay.hide();
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ]))));
  }

  Future<File> _compressImage(File file) async {
    try {
      print("Original Image Size: ${file.lengthSync() / 1024} KB");
      final imageBytes = await file.readAsBytes();
      img.Image? image = img.decodeImage(imageBytes);

      if (image == null) {
        throw Exception("Failed to decode image");
      }

      // Resize the image (optional)
      img.Image resizedImage = img.copyResize(image, width: 800);

      // Compress image
      final compressedBytes = img.encodeJpg(resizedImage,
          quality: 80); // Use realistic quality level

      // Generate unique filename
      final tempDir = Directory.systemTemp;
      final uniqueFileName =
          '${DateTime.now().millisecondsSinceEpoch}_${path.basename(file.path)}';
      final tempFile = File('${tempDir.path}/$uniqueFileName');
      await tempFile.writeAsBytes(compressedBytes);

      print("Compressed Image Size: ${tempFile.lengthSync() / 1024} KB");

      return tempFile;
    } catch (e) {
      print("Error compressing image: $e");
      return file;
    }
  }
}

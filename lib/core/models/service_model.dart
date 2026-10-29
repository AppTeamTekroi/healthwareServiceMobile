/// Strongly-typed wrapper for the `service` row + joined equipment/engineer
/// fields the API returns. All fields are nullable since not every endpoint
/// returns every column.
class ServiceModel {
  // ---- service table ----
  final int? id;
  final int? serviceRequestId;
  final String? serviceNoPrefix;
  final int? equipmentId;
  final String? equipmentRegion;
  final String? customerId;
  final String? bpCode;
  final String? requestBy;
  final String? requestMobile;
  final int? serviceType; // 1=Book/Breakdown, 2=PMS, 3=Enquiry
  final String? bookType;
  final String? bookField;
  final String? enquiryType;
  final String? enquiryField;
  final String? enquiryEquipment;
  final String? enquiryEquipmentOther;
  final String? enquiryRequest;
  final String? enquiryRequestOther;
  final String? faultCategory;
  final String? faultCategoryOthers;
  final String? priority;
  final String? serviceDate;
  final String? remarks;
  final String? reason;
  final int? serviceStatus; // 0..12 see status mapping
  final String? requestType; // m / s
  final String? feedback;
  final String? generatedCode;
  final String? hospital;
  final String? department;
  final String? product;
  final String? image;
  final String? servicePdf;
  final String? createdAt;
  final String? updatedAt;

  // ---- joined equipment fields ----
  final String? equipmentName;
  final String? model;
  final String? serialNo;
  final String? dateOfInstallation;
  final String? region;
  final String? expiryOfWarranty;
  final String? typeOfContract;
  final String? contractEndDate;
  final int? warrantyStatus;
  final int? contractStatus;
  final int? spareUsage;

  // ---- joined engineer rows ----
  final List<dynamic> engineers;

  final Map<String, dynamic> raw;

  ServiceModel({
    this.id,
    this.serviceRequestId,
    this.serviceNoPrefix,
    this.equipmentId,
    this.equipmentRegion,
    this.customerId,
    this.bpCode,
    this.requestBy,
    this.requestMobile,
    this.serviceType,
    this.bookType,
    this.bookField,
    this.enquiryType,
    this.enquiryField,
    this.enquiryEquipment,
    this.enquiryEquipmentOther,
    this.enquiryRequest,
    this.enquiryRequestOther,
    this.faultCategory,
    this.faultCategoryOthers,
    this.priority,
    this.serviceDate,
    this.remarks,
    this.reason,
    this.serviceStatus,
    this.requestType,
    this.feedback,
    this.generatedCode,
    this.hospital,
    this.department,
    this.product,
    this.image,
    this.servicePdf,
    this.createdAt,
    this.updatedAt,
    this.equipmentName,
    this.model,
    this.serialNo,
    this.dateOfInstallation,
    this.region,
    this.expiryOfWarranty,
    this.typeOfContract,
    this.contractEndDate,
    this.warrantyStatus,
    this.contractStatus,
    this.spareUsage,
    this.engineers = const [],
    this.raw = const {},
  });

  factory ServiceModel.fromMap(Map<String, dynamic> m) {
    int? asInt(dynamic v) {
      if (v == null) return null;
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse('$v');
    }

    String? asStr(dynamic v) => v?.toString();

    return ServiceModel(
      id: asInt(m['id']),
      serviceRequestId: asInt(m['serviceRequestId'] ?? m['service_id']),
      serviceNoPrefix: asStr(m['service_no_prefix']),
      equipmentId: asInt(m['equipmentId']),
      equipmentRegion: asStr(m['equipment_region']),
      customerId: asStr(m['customerId']),
      bpCode: asStr(m['bp_code']),
      requestBy: asStr(m['request_by']),
      requestMobile: asStr(m['request_mobile']),
      serviceType: asInt(m['service_type']),
      bookType: asStr(m['book_type']),
      bookField: asStr(m['book_field']),
      enquiryType: asStr(m['enquiry_type']),
      enquiryField: asStr(m['enquiry_field']),
      enquiryEquipment: asStr(m['enquiry_equipment']),
      enquiryEquipmentOther: asStr(m['enquiry_equipment_other']),
      enquiryRequest: asStr(m['enquiry_request']),
      enquiryRequestOther: asStr(m['enquiry_request_other']),
      faultCategory: asStr(m['fault_category']),
      faultCategoryOthers: asStr(m['fault_category_others']),
      priority: asStr(m['priority']),
      serviceDate: asStr(m['service_date']),
      remarks: asStr(m['remarks']),
      reason: asStr(m['reason']),
      serviceStatus: asInt(m['service_status']),
      requestType: asStr(m['request_type']),
      feedback: asStr(m['feedback']),
      generatedCode: asStr(m['generated_code']),
      hospital: asStr(m['hospital']),
      department: asStr(m['department']),
      product: asStr(m['product']),
      image: asStr(m['image']),
      servicePdf: asStr(m['service_pdf']),
      createdAt: asStr(m['createdAt']),
      updatedAt: asStr(m['updatedAt']),
      equipmentName: asStr(m['equipment_name']),
      model: asStr(m['model']),
      serialNo: asStr(m['serial_no']),
      dateOfInstallation: asStr(m['Date_of_installation']),
      region: asStr(m['Region']),
      expiryOfWarranty: asStr(m['expiry_of_warranty']),
      typeOfContract: asStr(m['type_of_contract']),
      contractEndDate: asStr(m['contract_end_date']),
      warrantyStatus: asInt(m['warranty_status']),
      contractStatus: asInt(m['contract_status']),
      spareUsage: asInt(m['spare_usage']),
      engineers: (m['engineers'] as List?) ?? const [],
      raw: m,
    );
  }

  /// Convenience: original Map-style access for fields that we haven't typed.
  dynamic operator [](String key) => raw[key];
}

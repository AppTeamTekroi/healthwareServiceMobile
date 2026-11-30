class URLConst {
   // static const baseURL = "http://127.0.0.1:8000/api/";
 // static const baseURL = "http://10.0.2.2:8000/api/";

  // static const baseURL = "http://172.26.22.28:8000/api/";

  // static const baseURL = "http://192.168.1.105:8000/api";
  // static const baseURL = "https://app.c360.zone/healthware/api/";
  // static const baseURL = "https://app.c360.zone/healthware/api/";
  // static const baseURL = "https://healthwaretravel.in/healthware_dev/public/api/";
  static const baseURL = "https://healthwaretravel.in/healthware/public/api/";

  /// Origin without `/api/` so public files like `service_pdfs/19.pdf` can be opened.
  static String get publicOrigin {
    var origin = baseURL.replaceAll('/api/', '/').replaceAll('/api', '/');
    if (!origin.endsWith('/')) origin = '$origin/';
    return origin;
  }

  static String resolvePublicUrl(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    return '$publicOrigin${value.startsWith('/') ? value.substring(1) : value}';
  }

  static const loginURL = "mobile_login";
  static const generateOtp = "generate-otp";

  static const generateclosingOtp = "verification-otp";

  // Guest QR raise request (serial from equipment QR)
  static const guestEquipmentBySerial = "guest/equipment-by-serial";
  static const guestBreakdowns = "guest/breakdowns";
  static const guestPmsVisits = "guest/pms-visits";
  static const guestSendOtp = "guest/send-otp";
  static const guestVerifyOtp = "guest/verify-otp";
  static const guestServiceRequest = "guest/service-request";

  // static const logout = "http://183.82.2.246:8000/EPEQRCODESCAN_TRP/XSJS/logout.xsjs?sessionID=099032a0-1e66-11ef-8000-d4f5ef60ffbc";

  static const customers = "get-customers?draw=1&length=10&start=0";
  static const customersInfo = "get-customer-info/";

  static const Equipment_list = 'equipmentList/';
  static const breakdowns = 'breakdowns';

  static const storeService = 'service-request';
  static const storeEnquiry = 'enquiry';
  static const enquiries = 'enquiries';
  static const handleEnquiry = 'enquiry-handle';
  static const enquiryReply = 'enquiry-reply';
  static const updateService = 'updateService';
  static const cancelService = 'cancel-service-request';
  static const reopenService = 'reopen-service-request';
  static const serviceFeedback = 'service_request_feedback';

  static const serviveHistory = 'equipmentServices/';

  static const customerServices_list = 'customerServiceList/';
  static const serviceById = 'get_service_request/';
  static const EnginnerServices_list = 'enginnerServiceList/';
  static const profile = 'profile/';


  static const serviveWorkflow = 'getWorkFlow/';
  static const serviveFeedback = 'getServiceRequestFeedbacks/';

  //
  static const managerServices = 'get_service_request';

  static const startWork = 'engineer_start';
  static const updateBookField = 'update-book-field';
  static const generateServiceReport = 'generate-service-report';
  static const serviceChecklist = 'service-checklist/';
  static const serviceChecklistCompleteBatch = 'service-checklist/complete-batch';
  static const pmsChecklistForEquipment = 'pms-checklist/for-equipment/';
 // static const endWork = 'engineer_end';

  static const spareList = "spare-list";
  static const searchSpares = "search-spares";
  static const spare_Request = "spare-request-list";
  static const storespare_Request = "spare-request";
  static const spareUpdate = "approveReject";
  static const spareSyncSap = "spare-sync-sap";
  static const cancelSpare = "cancel-spare-request";
  static const spareReceived = "spare-received";
  static const spareUsed = "spare-used";
  static const engineerStock = "engineer-stock";
  static const spareFromStock = "spare-from-stock";






  static const engineer_list = "engineerList";

  static const action_list = "service_action/";

  static const assign_engineer = "assignEngineer";

  static const raise_request = "raise_request";
  static const manager_customer_list = "customerList";
  static const manager_overview = "overview";

  // ---- PMS endpoints ----
  static const pms_schedule = "pms/schedule";
  static const pms_upcoming = "pms/upcoming";
  static const pms_contract_visits = "pms/contract-visits";
  static const pms_reschedule = "pms/reschedule";
  static const pms_convert_to_service = "pms/convert-to-service";
  static const pms_refresh_overdue = "pms/refresh-overdue";

  // AERB licence expiry (RSM / NSM)
  static const aerb_upcoming = "aerb/upcoming";
  static const aerb_notify_expiry = "aerb/notify-expiry";







  static const contactApi = 'contact?customerId=';
  // static const addressApi = 'address/';

  static const addTocart = "quotation-cart";

  static const getuser_cart = "get-quotation-cart/";
  static const create_quatation = "create-quotation/";
  static const quatations_list = "get-quotations?draw=1&length=10&start=0&branch_count=10&status=&search_quotation";
  static const quatations_details = "quotation/";
  static const contact = "get-customer-contacts/";
  static const billing = "get-cust-bill-addresses/";

  static const shipping = "get-cust-ship-addresses/";
  static const payterm = "get-payment-terms";
  static const branch = "get-branches";
  static const categories = "get-categories";
  static const subCategories = "get-subcategories";
  static const salesEmpName = "sales-emps";
  static const countries = "countries";
  static const searchByGstin = "search-customer-by-gstin?gstNumber=36AAICT3277B1ZD";

  static const products = "get-items";
  static const products_quat = "get-cust-items-price/";

  static const issueforproduction = "http://183.82.2.246:8000/EPEQRCODESCAN_TRP/XSJS/Post_Issue_for_Production.xsjs";

  static const receipt = "http://183.82.2.246:8000/EPEQRCODESCAN_TRP/XSJS/Post_Receipt_for_Production.xsjs";

  static const requiredissueproduction = "http://183.82.2.246:8000/EPEQRCODESCAN_TRP/XSJS/PostInentoryTransferRequest.xsjs";
}


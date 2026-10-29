class URLConst {
   // static const baseURL = "http://127.0.0.1:8000/api/";
 // static const baseURL = "http://10.0.2.2:8000/api/";

  // static const baseURL = "http://172.26.22.28:8000/api/";
  // static const baseURL = "https://app.c360.zone/healthware/api/";
  static const baseURL = "https://app.c360.zone/healthware/api/";

  static const loginURL = "mobile_login";
  static const generateOtp = "generate-otp";

  static const generateclosingOtp = "verification-otp";

  static const logout = "http://183.82.2.246:8000/EPEQRCODESCAN_TRP/XSJS/logout.xsjs?sessionID=099032a0-1e66-11ef-8000-d4f5ef60ffbc";

  static const customers = "get-customers?draw=1&length=10&start=0";
  static const customersInfo = "get-customer-info/";

  static const Equipment_list = 'equipmentList/';

  static const storeService = 'service-request';
  static const updateService = 'updateService';
  static const serviceFeedback = 'service_request_feedback';

  static const serviveHistory = 'equipmentServices/';

  static const customerServices_list = 'customerServiceList/';
  static const EnginnerServices_list = 'enginnerServiceList/';
  static const profile = 'profile/';


  static const serviveWorkflow = 'getWorkFlow/';
  static const serviveFeedback = 'getServiceRequestFeedbacks/';

  //
  static const managerServices = 'get_service_request';

  static const startWork = 'engineer_start';
 // static const endWork = 'engineer_end';

  static const spareList = "spare-list";
  static const spare_Request = "spare-request-list";
  static const storespare_Request = "spare-request";
  static const spareUpdate = "approveReject";






  static const engineer_list = "engineerList";

  static const action_list = "service_action/";

  static const assign_engineer = "assignEngineer";

  static const raise_request = "raise_request";
  static const manager_customer_list = "customerList";
  static const manager_overview = "overview";

  // ---- PMS endpoints ----
  static const pms_schedule = "pms/schedule";
  static const pms_upcoming = "pms/upcoming";
  static const pms_reschedule = "pms/reschedule";
  static const pms_convert_to_service = "pms/convert-to-service";
  static const pms_refresh_overdue = "pms/refresh-overdue";







  static const contactApi = 'contact?customerId=';
  static const addressApi = 'address/';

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


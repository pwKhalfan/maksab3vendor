import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/order/domain/models/update_status_body_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_cancellation_body_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_details_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/running_order_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/edit_history_log_model.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/order/domain/services/order_service_interface.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';

class OrderController extends GetxController implements GetxService {
  final OrderServiceInterface orderServiceInterface;
  OrderController({required this.orderServiceInterface});

  List<OrderModel>? _orderList;
  List<OrderModel>? get orderList => _orderList;

  List<OrderModel>? _runningOrderList;
  List<OrderModel>? get runningOrderList => _runningOrderList;

  List<RunningOrderModel>? _runningOrders;
  List<RunningOrderModel>? get runningOrders => _runningOrders;

  List<OrderModel>? _historyOrderList;
  List<OrderModel>? get historyOrderList => _historyOrderList;

  List<OrderDetailsModel>? _orderDetailsModel;
  List<OrderDetailsModel>? get orderDetailsModel => _orderDetailsModel;

  List<EditLog>? _editLogList;
  List<EditLog>? get editLogList => _editLogList;

  int _editLogTotalSize = 0;
  int get editLogTotalSize => _editLogTotalSize;

  int _editLogOffset = 1;
  int get editLogOffset => _editLogOffset;

  bool _editLogPaginating = false;
  bool get editLogPaginating => _editLogPaginating;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  int _orderIndex = 0;
  int get orderIndex => _orderIndex;

  bool _campaignOnly = false;
  bool get campaignOnly => _campaignOnly;

  String _otp = '';
  String get otp => _otp;

  int _historyIndex = 0;
  int get historyIndex => _historyIndex;

  final List<String> _statusList = ['all', 'delivered', 'refunded'];
  List<String> get statusList => _statusList;

  bool _paginate = false;
  bool get paginate => _paginate;

  int? _pageSize;
  int? get pageSize => _pageSize;

  List<int> _offsetList = [];

  int _offset = 1;
  int get offset => _offset;

  String _orderType = 'all';
  String get orderType => _orderType;

  OrderModel? _orderModel;
  OrderModel? get orderModel => _orderModel;

  List<Data>? _orderCancelReasons;
  List<Data>? get orderCancelReasons => _orderCancelReasons;

  String? _cancelReason = '';
  String? get cancelReason => _cancelReason;

  bool _showDeliveryImageField = false;
  bool get showDeliveryImageField => _showDeliveryImageField;

  List<XFile> _pickedPrescriptions = [];
  List<XFile> get pickedPrescriptions => _pickedPrescriptions;

  bool _hideNotificationButton = false;
  bool get hideNotificationButton => _hideNotificationButton;

  int get totalOrderCount => runningOrders?.fold<int>(0,  (sum, r) => sum + r.orderList.length) ?? 0;

  // Future<bool> sendDeliveredNotification(int? orderID) async {
  //   _hideNotificationButton = true;
  //   update();
  //   bool isSuccess = await orderServiceInterface.sendDeliveredNotification(orderID);
  //   _hideNotificationButton = false;
  //   update();
  //   return isSuccess;
  // }

  Future<bool> sendDeliveredNotification(int? orderID) async {
    _hideNotificationButton = true;
    update(['notification_button']); 
    
    bool isSuccess = await orderServiceInterface.sendDeliveredNotification(orderID);
    
    _hideNotificationButton = false;
    update(['notification_button']);
    return isSuccess;
  }

  void changeDeliveryImageStatus({bool isUpdate = true}){
    _showDeliveryImageField = !_showDeliveryImageField;
    if(isUpdate) {
      update();
    }
  }

  void pickPrescriptionImage({required bool isRemove, required bool isCamera}) async {
    if(isRemove) {
      _pickedPrescriptions = [];
    }else {
      XFile? xFile = await ImagePicker().pickImage(source: isCamera ? ImageSource.camera : ImageSource.gallery, imageQuality: 50);
      if(xFile != null) {
        _pickedPrescriptions.add(xFile);
        if(Get.isDialogOpen!){
          Get.back();
        }
      }
      update();
    }
  }

  void removePrescriptionImage(int index) {
    _pickedPrescriptions.removeAt(index);
    update();
  }

  void setOrderCancelReason(String? reason){
    _cancelReason = reason;
    update();
  }

  Future<void> getOrderCancelReasons() async {
    OrderCancellationBodyModel? orderCancellationBody = await orderServiceInterface.getCancelReasons();
    if (orderCancellationBody != null) {
      _orderCancelReasons = [];
      for (var element in orderCancellationBody.data!) {
        _orderCancelReasons!.add(element);
      }
    }
    update();
  }

  void clearPreviousData(){
    _orderDetailsModel = null;
    _orderModel = null;
  }

  Future<void> getOrderDetails(int orderId) async {
    print('🔄 [GET_ORDER_DETAILS] Fetching order status for OrderID: $orderId');
    OrderModel? orderModel = await orderServiceInterface.getOrderWithId(orderId);
    if(orderModel != null) {
      print('✅ [GET_ORDER_DETAILS] Order fetched - Current Status: ${orderModel.orderStatus}, Edited: ${orderModel.edited}');
      _orderModel = orderModel;
    } else {
      print('❌ [GET_ORDER_DETAILS] Failed to fetch order');
    }
    update();
  }

  Future<void> getCurrentOrders() async {
    List<OrderModel>? runningOrderList = await orderServiceInterface.getCurrentOrders();
    if(runningOrderList != null) {
      _runningOrderList = [];
      _runningOrders = [
        RunningOrderModel(status: 'pending', orderList: []),
        RunningOrderModel(status: 'confirmed', orderList: []),
        RunningOrderModel(status: Get.find<SplashController>().configModel!.moduleConfig!.module!.showRestaurantText! ? 'cooking' : 'processing', orderList: []),
        RunningOrderModel(status: 'ready_for_handover', orderList: []),
        RunningOrderModel(status: 'food_on_the_way', orderList: []),
      ];
      _runningOrderList!.addAll(runningOrderList);
      _campaignOnly = true;
      toggleCampaignOnly();
    } else {
      update();
    }
  }

  Future<void> getPaginatedOrders(int offset, bool reload) async {
    if(offset == 1 || reload) {
      _offsetList = [];
      _offset = 1;
      if(reload) {
        _historyOrderList = null;
      }
      update();
    }
    if (!_offsetList.contains(offset)) {
      _offsetList.add(offset);
      PaginatedOrderModel? historyOrderModel = await orderServiceInterface.getPaginatedOrderList(offset, _statusList[_historyIndex]);
      if (historyOrderModel != null) {
        if (offset == 1) {
          _historyOrderList = [];
        }
        _historyOrderList!.addAll(historyOrderModel.orders!);
        _pageSize = historyOrderModel.totalSize;
        _paginate = false;
        update();
      }
    } else {
      if(_paginate) {
        _paginate = false;
        update();
      }
    }
  }

  void showBottomLoader() {
    _paginate = true;
    update();
  }

  void setOffset(int offset) {
    _offset = offset;
  }

  void setOrderType(String type) {
    _orderType = type;
    getPaginatedOrders(1, true);
  }

  Future<bool> updateOrderStatus(int? orderID, String status, {bool back = false, String? reason, String? processingTime, bool fromNotification = false}) async {
    final bool tracksThisOrder = _orderModel != null && _orderModel!.id == orderID;
    final String? previousStatus = tracksThisOrder ? _orderModel!.orderStatus : null;
    // The swipe button is keyed by status, so it stays on the old action until
    // this model changes. The details request only ran on a 10s timer.
    if (tracksThisOrder && previousStatus != status) {
      _orderModel!.orderStatus = status;
    }
    _isLoading = true;
    update();
    List<MultipartBody> pickedPrescriptions = orderServiceInterface.processMultipartData(_pickedPrescriptions);
    UpdateStatusBodyModel updateStatusBody = UpdateStatusBodyModel(
      orderId: orderID, status: status, otp: status == 'delivered' ? _otp : null, processingTime: processingTime, reason: reason,
    );
    ResponseModel responseModel = await orderServiceInterface.updateOrderStatus(updateStatusBody, pickedPrescriptions);
    // Only close dialog if one is open (like confirmation dialogs)
    if(Get.isDialogOpen == true) {
      Get.back(result: responseModel.isSuccess);
    }
    if(responseModel.isSuccess) {
      if(back && fromNotification) {
        Get.offAllNamed(RouteHelper.getInitialRoute());
      }else if(back && !fromNotification){
        Get.back();
      }
      if (orderID != null && tracksThisOrder && !back) {
        await getOrderDetails(orderID);
      }
      getCurrentOrders();
      Get.find<ProfileController>().getProfile();
      showCustomSnackBar(responseModel.message, isError: false);
    }else {
      if (tracksThisOrder && previousStatus != null && _orderModel?.id == orderID) {
        _orderModel!.orderStatus = previousStatus;
      }
      showCustomSnackBar(responseModel.message, isError: true);
    }
    _isLoading = false;
    update();
    return responseModel.isSuccess;
  }

  Future<bool> updateOrderAmount(int orderID, String amount, bool isItemPrice) async {
    _isLoading = true;
    update();
    Map<String, String> body = <String,String>{};
    if(isItemPrice){
      body['_method'] = 'PUT';
      body['order_id'] = orderID.toString();
      body['order_amount'] = amount;
    }else{
      body['_method'] = 'PUT';
      body['order_id'] = orderID.toString();
      body['discount_amount'] = amount;
    }
    ResponseModel responseModel = await orderServiceInterface.updateOrderAmount(body);
    if(responseModel.isSuccess) {
      await getOrderDetails(orderID);
      Get.back();
      showCustomSnackBar(responseModel.message, isError: false);
    }else {
      showCustomSnackBar(responseModel.message, isError: true);
    }
    _isLoading = false;
    update();
    return responseModel.isSuccess;
  }

  Future<void> getOrderItemsDetails(int orderID) async {
    _orderDetailsModel = null;
    if(_orderModel != null && !_orderModel!.prescriptionOrder!){
      List<OrderDetailsModel>? orderDetailsModel = await orderServiceInterface.getOrderDetails(orderID);
      if(orderDetailsModel != null) {
        _orderDetailsModel = [];
        _orderDetailsModel!.addAll(orderDetailsModel);
      }
      update();
    }else{
      _orderDetailsModel = [];
    }
  }

  Future<void> getEditHistoryLog(int orderId, int offset, {bool reload = false}) async {
    if(offset == 1 || reload) {
      _editLogOffset = 1;
      _editLogList = null;
      update();
    }
    EditHistoryLogModel? editHistoryLogModel = await orderServiceInterface.getEditHistoryLog(orderId, offset);
    if(editHistoryLogModel != null) {
      if(offset == 1) {
        _editLogList = [];
      }
      _editLogList ??= [];
      _editLogList!.addAll(editHistoryLogModel.editLogs ?? []);
      _editLogTotalSize = editHistoryLogModel.totalSize ?? 0;
      _editLogOffset = offset;
    } else if(offset == 1) {
      _editLogList = [];
    }
    _editLogPaginating = false;
    update();
  }

  void showEditLogBottomLoader() {
    _editLogPaginating = true;
    update();
  }

void setOrderIndex(int index) {
  if (_orderIndex == index) return;
  _orderIndex = index;
  
  // Frame 1: Updates ONLY the tab highlight (~2 ms)
  update(['running_header']); 

  // Frame 2: Updates the list on the VERY NEXT engine frame (~10 ms)
  SchedulerBinding.instance.addPostFrameCallback((_) {
    update(['running_list']);
  });
}

  void setOtp(String otp) {
    _otp = otp;
    if(otp != '') {
      update();
    }
  }

  void setHistoryIndex(int index) {
    _historyIndex = index;
    getPaginatedOrders(offset, true);
    update();
  }

  String? getBluetoothMacAddress() => orderServiceInterface.getBluetoothAddress();

  void setBluetoothMacAddress(String? address) => orderServiceInterface.setBluetoothAddress(address);

  List<OrderModel> get currentOrderList {
    if (_runningOrders != null && _runningOrders!.isNotEmpty && _orderIndex < _runningOrders!.length) {
      return _runningOrders![_orderIndex].orderList;
    }
    return [];
  }

  void toggleCampaignOnly({bool notify = true}) {
    _campaignOnly = !_campaignOnly;
    
    if (_runningOrderList == null) return;

    // Reset lists efficiently
    for (var runningOrder in _runningOrders!) {
      runningOrder.orderList.clear();
    }

    final isDeliveryman = Get.find<SplashController>().configModel!.orderConfirmationModel == 'deliveryman';
    final selfDelivery = Get.find<ProfileController>().profileModel?.stores?.selfDeliverySystem == 1;
    
    for (final order in _runningOrderList!) {
      if (_campaignOnly && order.itemCampaign != 1) continue;

      final status = order.orderStatus;
      if (status == 'pending' && (!isDeliveryman || order.orderType == 'take_away' || selfDelivery)) {
        _runningOrders![0].orderList.add(order);
      } else if (status == 'confirmed' || (status == 'accepted' && order.confirmed != null)) {
        _runningOrders![1].orderList.add(order);
      } else if (status == 'processing') {
        _runningOrders![2].orderList.add(order);
      } else if (status == 'handover') {
        _runningOrders![3].orderList.add(order);
      } else if (status == 'picked_up') {
        _runningOrders![4].orderList.add(order);
      }
    }

    if (notify) {
      update(['campaign_checkbox', 'running_header', 'running_list']);
    }
  }


}
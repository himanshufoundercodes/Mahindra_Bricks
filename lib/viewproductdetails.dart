import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mahindra_bricks/url_launcher.dart';
import 'package:mahindra_bricks/utils/utils.dart';
import 'package:mahindra_bricks/viewmodel/addorder_viewmodel.dart';
import 'package:mahindra_bricks/viewmodel/ordersListviewmodel.dart';
import 'package:mahindra_bricks/viewmodel/recievedpaymentview_model.dart';
import 'package:mahindra_bricks/viewmodel/updateorderview_model.dart';
import 'package:mahindra_bricks/viewmodel/user_view_model.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'Constant/Constant_Appbar.dart';
import 'Constant/Constant_Color.dart';
import 'Constant/Constantpaymentcard.dart';
import 'Constant/ConstnatTextfield.dart';
import 'Constant/Constnat_Appbutton.dart';
import 'Constant/Sizes.dart';
import 'EditproductDetails.dart';
import 'core/constant/api_constant.dart';
import 'model/orderlist_model.dart';
import 'model/clistlist_model.dart';
import 'viewmodel/clientview_model.dart';
import 'model/vehicle_model.dart';
import 'viewmodel/vehicle_viewmodel.dart';

class OrderPaymentStorage {
  static String _getKey(int orderId) => 'order_payments_$orderId';

  static Future<List<OrderPaymentItem>> getPayments(int orderId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonStr = prefs.getString(_getKey(orderId));
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List decoded = jsonDecode(jsonStr);
        return decoded
            .map((e) => OrderPaymentItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      debugPrint("Error loading order payments: $e");
    }
    return [];
  }

  static Future<void> savePayments(
    int orderId,
    List<OrderPaymentItem> payments,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List listMap = payments.map((e) => e.toJson()).toList();
      await prefs.setString(_getKey(orderId), jsonEncode(listMap));
    } catch (e) {
      debugPrint("Error saving order payments: $e");
    }
  }
}

class Viewproductdetails extends StatefulWidget {
  final OrderdsDataModel? orderData;
  Viewproductdetails({super.key, this.orderData});

  @override
  State<Viewproductdetails> createState() => _ViewproductdetailsState();
}

class _ViewproductdetailsState extends State<Viewproductdetails> {
  OrderdsDataModel? currentOrder;
  TextEditingController pendingBalanceController = TextEditingController();
  TextEditingController amountPaidController = TextEditingController();
  final TextEditingController subTotalController = TextEditingController();
  final TextEditingController transportController = TextEditingController();
  final TextEditingController labourController = TextEditingController();
  final TextEditingController discountController = TextEditingController();
  final TextEditingController totalController = TextEditingController();
  final TextEditingController amountWordsController = TextEditingController();
  bool isEditingAmount = false;
  bool isUpdatingAmount = false;
  bool isProductEditing = false;
  List<TextEditingController> productNameControllers = [];
  List<TextEditingController> sizeControllers = [];
  List<TextEditingController> colourControllers = [];
  List<TextEditingController> quantityControllers = [];
  List<TextEditingController> rateControllers = [];

  String selectedPaymentMode = 'Cash';
  String? selectedMode;
  String? selectedPayment;
  bool isPaymentExpanded = false;
  String selectedStatus = 'Pending';
  bool isVehicleDropdownOpen = false;
  VehicleModel? selectedVehicle;
  bool isOrderCompleted = false;
  List<OrderPaymentItem> paymentHistoryList = [];

  String _formatDateOnly(String? rawDate) {
    if (rawDate == null || rawDate.trim().isEmpty) return '';
    String str = rawDate.trim();
    if (str.contains(',')) {
      str = str.split(',')[0].trim();
    }
    if (str.contains('T')) {
      str = str.split('T')[0].trim();
    } else if (str.contains(' ')) {
      List<String> parts = str.split(' ');
      if (parts.length > 1 && parts[1].contains(':')) {
        str = parts[0].trim();
      }
    }
    return str;
  }

  String _formatTodayDate() {
    final now = DateTime.now();
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final day = now.day.toString().padLeft(2, '0');
    final month = months[now.month - 1];
    final year = now.year;
    return '$day $month $year';
  }

  void _addNewPaymentRecord(double amount, String mode) {
    final String formattedDate = _formatTodayDate();
    String formattedMode = mode;
    if (mode.toLowerCase() == 'upi') {
      formattedMode = 'UPI';
    } else if (mode.toLowerCase() == 'online') {
      formattedMode = 'Online';
    } else if (mode.toLowerCase() == 'cash') {
      formattedMode = 'Cash';
    }

    final newPayment = OrderPaymentItem(
      date: formattedDate,
      amount: amount.toStringAsFixed(2),
      mode: formattedMode,
      notes: 'Installment',
      addedBy: 'Admin',
    );
    paymentHistoryList.insert(0, newPayment);

    final order = currentOrder ?? widget.orderData;
    if (order != null) {
      OrderPaymentStorage.savePayments(order.id, paymentHistoryList);
    }
  }

  Future<void> _loadPaymentHistory() async {
    final order = widget.orderData ?? currentOrder;
    if (order == null) return;

    List<OrderPaymentItem> localPayments =
        await OrderPaymentStorage.getPayments(order.id);

    if (mounted) {
      setState(() {
        if (localPayments.isNotEmpty) {
          paymentHistoryList = localPayments;
        } else if (order.payments.isNotEmpty) {
          paymentHistoryList = List.from(order.payments);
          OrderPaymentStorage.savePayments(order.id, paymentHistoryList);
        } else {
          double adv =
              double.tryParse(order.advance_amount.replaceAll(',', '')) ?? 0;
          double paid =
              double.tryParse(order.amount_paid.replaceAll(',', '')) ?? 0;

          List<OrderPaymentItem> initialList = [];
          if (adv > 0) {
            initialList.add(
              OrderPaymentItem(
                date: _formatDateOnly(
                  order.order_date.isNotEmpty
                      ? order.order_date
                      : order.created_at,
                ),
                amount: order.advance_amount,
                mode: order.payment_mode.isNotEmpty
                    ? order.payment_mode
                    : 'Cash',
                notes: 'Advance',
                addedBy: 'Admin',
              ),
            );
          }

          if (paid > 0 && paid != adv) {
            double diff = paid - adv;
            if (diff > 0) {
              initialList.add(
                OrderPaymentItem(
                  date: _formatDateOnly(
                    order.updated_at.isNotEmpty
                        ? order.updated_at
                        : order.created_at,
                  ),
                  amount: diff.toStringAsFixed(2),
                  mode: order.payment_mode.isNotEmpty
                      ? order.payment_mode
                      : 'Cash',
                  notes: 'Installment',
                  addedBy: 'Admin',
                ),
              );
            }
          }

          if (initialList.isNotEmpty) {
            paymentHistoryList = initialList;
            OrderPaymentStorage.savePayments(order.id, paymentHistoryList);
          }
        }
      });
    }
  }

  Future<void> receivePaymentApi() async {
    final order = currentOrder ?? widget.orderData;
    if (order == null) {
      Utils.showErrorMessage(context, 'Order details not available');
      return;
    }

    final double paidAmountInput =
        double.tryParse(amountPaidController.text.trim()) ?? 0;
    if (paidAmountInput <= 0) {
      Utils.showErrorMessage(context, 'Please enter valid payment amount');
      return;
    }

    final String mode = selectedPaymentMode;
    final int paymentOption =
        (mode.toLowerCase() == 'online' || mode.toLowerCase() == 'upi') ? 2 : 1;

    final paymentViewModel = Provider.of<ReceivePaymentViewModel>(
      context,
      listen: false,
    );

    bool success = await paymentViewModel.receivePayment(
      url: '${ApiConstants.baseUrl}orders/${order.id}/pay',
      amount: paidAmountInput,
      paymentOption: paymentOption,
    );

    if (mounted) {
      if (success) {
        amountPaidController.clear();

        dynamic respData =
            paymentViewModel.paymentResponse?['data'] ??
            paymentViewModel.paymentResponse?['order'];

        setState(() {
          _addNewPaymentRecord(paidAmountInput, mode);

          if (respData != null && respData is Map<String, dynamic>) {
            currentOrder = OrderdsDataModel.fromJson(respData);
            if (currentOrder!.payments.isNotEmpty) {
              paymentHistoryList = List.from(currentOrder!.payments);
              OrderPaymentStorage.savePayments(order.id, paymentHistoryList);
            }
          } else {
            final baseOrder = currentOrder ?? widget.orderData!;
            double oldPaid =
                double.tryParse(baseOrder.amount_paid.replaceAll(',', '')) ?? 0;
            double totalAmt =
                double.tryParse(baseOrder.total_amount.replaceAll(',', '')) ??
                0;
            double advAmt =
                double.tryParse(baseOrder.advance_amount.replaceAll(',', '')) ??
                0;
            double newPaid = oldPaid + paidAmountInput;
            double newRem = totalAmt - (newPaid + advAmt);
            if (newRem < 0) newRem = 0;

            currentOrder = OrderdsDataModel(
              id: baseOrder.id,
              order_number: baseOrder.order_number,
              invoice_no: baseOrder.invoice_no,
              client_id: baseOrder.client_id,
              client_name: baseOrder.client_name,
              client_mobile: baseOrder.client_mobile,
              client_address: baseOrder.client_address,
              delivery_address: baseOrder.delivery_address,
              delivery_location: baseOrder.delivery_location,
              delivery_date: baseOrder.delivery_date,
              vehicle_number: baseOrder.vehicle_number,
              order_type: baseOrder.order_type,
              order_status: baseOrder.order_status,
              dispatch_status: baseOrder.dispatch_status,
              sub_total: baseOrder.sub_total,
              transport_charge: baseOrder.transport_charge,
              labour_charge: baseOrder.labour_charge,
              discount: baseOrder.discount,
              total_amount: baseOrder.total_amount,
              advance_amount: baseOrder.advance_amount,
              amount_paid: newPaid.toStringAsFixed(2),
              remaining_balance: newRem.toStringAsFixed(2),
              payment_mode: mode,
              order_date: baseOrder.order_date,
              notes: baseOrder.notes,
              created_at: baseOrder.created_at,
              updated_at: baseOrder.updated_at,
              payment_status: newRem <= 0 ? 'Paid' : 'Partial',
              total_pieces: baseOrder.total_pieces,
              amount_in_words: baseOrder.amount_in_words,
              invoice_url: baseOrder.invoice_url,
              items: baseOrder.items,
              primary_item: baseOrder.primary_item,
              payments: paymentHistoryList,
            );
          }
        });

        Provider.of<OrdersListViewModel>(context, listen: false).OrdersApi();

        Utils.showSuccessMessage(context, 'Payment Received Successfully!');
      } else {
        Utils.showErrorMessage(
          context,
          paymentViewModel.errorMessage ?? 'Payment Failed',
        );
      }
    }
  }

  void _recalculateTotal(String _) {
    final sub = double.tryParse(subTotalController.text.trim()) ?? 0;
    final trans = double.tryParse(transportController.text.trim()) ?? 0;
    final lab = double.tryParse(labourController.text.trim()) ?? 0;
    final disc = double.tryParse(discountController.text.trim()) ?? 0;
    final tot = sub + trans + lab - disc;
    setState(() {
      totalController.text = tot.toStringAsFixed(2);
    });
  }

  Widget _buildEditAmountField(
    String label,
    TextEditingController controller, {
    ValueChanged<String>? onChanged,
    bool readOnly = false,
  }) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF737B83),
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: SizedBox(
            height: Sizes.screenHeight * 0.047,
            child: TextField(
              controller: controller,
              readOnly: readOnly,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              onChanged: onChanged,
              decoration: InputDecoration(
                contentPadding: EdgeInsets.symmetric(
                  horizontal: Sizes.screenWidth * 0.025,
                  vertical: Sizes.screenHeight * 0.01,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Color(0xFF702B1C)),
                ),
                filled: readOnly,
                fillColor: readOnly ? Colors.grey.shade100 : Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> saveAmountDetails(OrderdsDataModel order) async {
    setState(() {
      isUpdatingAmount = true;
    });

    try {
      final transport = double.tryParse(transportController.text.trim()) ?? 0;
      final labour = double.tryParse(labourController.text.trim()) ?? 0;
      final discount = double.tryParse(discountController.text.trim()) ?? 0;

      List<Map<String, dynamic>> itemsPayload = [];
      if (order.items.isNotEmpty) {
        for (var item in order.items) {
          itemsPayload.add({
            "product_id": int.tryParse(item.product_id.toString()) ?? 1,
            "quantity": int.tryParse(item.quantity.toString()) ?? 1,
            "rate": double.tryParse(item.rate.toString()) ?? 0,
          });
        }
      } else {
        itemsPayload.add({
          "product_id": order.primary_item != null ? (int.tryParse(order.primary_item!.product_id.toString()) ?? 1) : 1,
          "quantity": int.tryParse(order.primary_item!.quantity.toString()) ?? 1,
          "rate": double.tryParse(order.primary_item!.rate.toString()) ?? 0,
        });
      }

      final addOrderVM = Provider.of<AddOrderViewModel>(
        context,
        listen: false,
      );

      bool success = await addOrderVM.orderApi(
        order.client_id.toString(),
        order.delivery_date.isNotEmpty ? order.delivery_date.split('T')[0] : '2026-12-10',
        order.delivery_address.isNotEmpty ? order.delivery_address : 'N/A',
        order.vehicle_number.isNotEmpty ? order.vehicle_number : '',
        '2',
        transport.toString(),
        labour.toString(),
        discount.toString(),
        order.advance_amount.isNotEmpty ? order.advance_amount : '0',
        context,
        itemsPayload,
        orderId: order.id.toString(),
      );

      if (!mounted) return;

      if (success) {
        await Provider.of<OrdersListViewModel>(
          context,
          listen: false,
        ).OrdersApi();

        if (!mounted) return;

        setState(() {
          isEditingAmount = false;
          final sub = double.tryParse(order.sub_total) ?? 1500;
          final tot = sub + transport + labour - discount;
          try {
            final ordersList = Provider.of<OrdersListViewModel>(context, listen: false).ordersListModel?.data ?? [];
            final found = ordersList.firstWhere((o) => o.id.toString() == order.id.toString());
            currentOrder = found;
          } catch (_) {
            currentOrder = OrderdsDataModel(
              id: order.id,
              order_number: order.order_number,
              invoice_no: order.invoice_no,
              client_id: order.client_id,
              client_name: order.client_name,
              client_mobile: order.client_mobile,
              client_address: order.client_address,
              delivery_address: order.delivery_address,
              delivery_location: order.delivery_location,
              delivery_date: order.delivery_date,
              vehicle_number: order.vehicle_number,
              order_type: order.order_type,
              order_status: order.order_status,
              dispatch_status: order.dispatch_status,
              sub_total: sub.toStringAsFixed(2),
              transport_charge: transport.toStringAsFixed(2),
              labour_charge: labour.toStringAsFixed(2),
              discount: discount.toStringAsFixed(2),
              total_amount: tot.toStringAsFixed(2),
              advance_amount: order.advance_amount,
              amount_paid: order.amount_paid,
              remaining_balance: (tot - (double.tryParse(order.amount_paid) ?? 0)).toStringAsFixed(2),
              payment_mode: order.payment_mode,
              order_date: order.order_date,
              notes: order.notes,
              created_at: order.created_at,
              updated_at: order.updated_at,
              payment_status: order.payment_status,
              total_pieces: order.total_pieces,
              amount_in_words: order.amount_in_words,
              invoice_url: order.invoice_url,
              items: order.items,
              primary_item: order.primary_item,
              payments: order.payments,
            );
          }
        });

        Utils.showSuccessMessage(context, 'Amount details updated successfully!');
      } else {
        Utils.showErrorMessage(context, addOrderVM.errorMessage ?? 'Failed to update amount details');
      }
    } finally {
      if (mounted) {
        setState(() {
          isUpdatingAmount = false;
        });
      }
    }
  }

  Future<void> _refreshOrderDetails() async {
    final targetOrder = currentOrder ?? widget.orderData;
    if (targetOrder == null) return;
    try {
      final ordersVM = Provider.of<OrdersListViewModel>(context, listen: false);
      await ordersVM.OrdersApi();
      final ordersList = ordersVM.allOrders.isNotEmpty
          ? ordersVM.allOrders
          : (ordersVM.ordersListModel?.data ?? []);
      final found = ordersList.firstWhere(
        (o) => o.id.toString() == targetOrder.id.toString(),
        orElse: () => targetOrder,
      );
      if (mounted) {
        setState(() {
          currentOrder = found;
          subTotalController.text = found.sub_total.toString();
          transportController.text = found.transport_charge.toString();
          labourController.text = found.labour_charge.toString();
          discountController.text = found.discount.toString();
          totalController.text = found.total_amount.toString();
        });
      }
    } catch (e) {
      debugPrint("Error refreshing order: $e");
    }
  }

  Future<void> saveProductDetails(OrderdsDataModel order) async {
    List<OrderItemsModel> newOrderItems = [];
    List<Map<String, dynamic>> updatedItems = [];

    int count = order.items.isNotEmpty ? order.items.length : 1;
    for (int i = 0; i < count; i++) {
      final pName = i < productNameControllers.length ? productNameControllers[i].text.trim() : 'Red Bricks';
      final size = i < sizeControllers.length ? sizeControllers[i].text.trim() : '230 × 110 × 70 mm';
      final colour = i < colourControllers.length ? colourControllers[i].text.trim() : 'Red';
      final qtyStr = i < quantityControllers.length ? quantityControllers[i].text.trim() : '3000';
      final rateStr = i < rateControllers.length ? rateControllers[i].text.trim() : '5.00';

      final qty = int.tryParse(qtyStr.replaceAll(RegExp(r'[^0-9]'), '')) ?? 1;
      final rate = double.tryParse(rateStr) ?? 0;
      final amount = qty * rate;

      final pId = i < order.items.length ? (int.tryParse(order.items[i].product_id.toString()) ?? 1) : 1;

      updatedItems.add({
        "product_id": pId,
        "product_name": pName,
        "dimensions": size,
        "colour": colour,
        "quantity": qty,
        "rate": rate,
        "amount": amount,
      });

      newOrderItems.add(
        OrderItemsModel(
          id: i < order.items.length ? order.items[i].id : 0,
          order_id: order.id.toString(),
          product_id: pId.toString(),
          product_name: pName,
          product_sku: i < order.items.length ? order.items[i].product_sku : 'RB-001',
          dimensions: size,
          colour: colour,
          quantity: qty.toString(),
          rate: rate.toString(),
          amount: amount.toStringAsFixed(2),
          created_at: order.created_at,
          updated_at: order.updated_at,
          image_url: i < order.items.length ? order.items[i].image_url : (order.primary_item?.image_url ?? ''),
        ),
      );
    }

    try {
      Map<String, dynamic> data = {
        "client_id": order.client_id,
        "client_mobile": order.client_mobile,
        "delivery_date": order.delivery_date,
        "delivery_address": order.delivery_address,
        "delivery_location": order.delivery_location,
        "vehicle_number": order.vehicle_number,
        "payment_option": 2,
        "sub_total": order.sub_total,
        "transport_charge": order.transport_charge,
        "labour_charge": order.labour_charge,
        "discount": order.discount,
        "total_amount": order.total_amount,
        "advance_amount": order.advance_amount,
        "amount_paid": order.amount_paid,
        "items": updatedItems,
      };

      await Provider.of<UpdateOrderViewModel>(
        context,
        listen: false,
      ).updateOrderApi(order.id.toString(), data);
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      isProductEditing = false;
      currentOrder = OrderdsDataModel(
        id: order.id,
        order_number: order.order_number,
        invoice_no: order.invoice_no,
        client_id: order.client_id,
        client_name: order.client_name,
        client_mobile: order.client_mobile,
        client_address: order.client_address,
        delivery_address: order.delivery_address,
        delivery_location: order.delivery_location,
        delivery_date: order.delivery_date,
        vehicle_number: order.vehicle_number,
        order_type: order.order_type,
        order_status: order.order_status,
        dispatch_status: order.dispatch_status,
        sub_total: order.sub_total,
        transport_charge: order.transport_charge,
        labour_charge: order.labour_charge,
        discount: order.discount,
        total_amount: order.total_amount,
        advance_amount: order.advance_amount,
        amount_paid: order.amount_paid,
        remaining_balance: order.remaining_balance,
        payment_mode: order.payment_mode,
        order_date: order.order_date,
        notes: order.notes,
        created_at: order.created_at,
        updated_at: order.updated_at,
        payment_status: order.payment_status,
        total_pieces: order.total_pieces,
        amount_in_words: order.amount_in_words,
        invoice_url: order.invoice_url,
        items: newOrderItems,
        primary_item: newOrderItems.isNotEmpty ? newOrderItems.first : order.primary_item,
        payments: order.payments,
      );
    });

    Utils.showSuccessMessage(context, 'Product details updated successfully!');
  }

  Future<void> _shareInvoice(OrderdsDataModel? order) async {
    if (order == null) {
      Utils.showErrorMessage(context, 'Order details not available');
      return;
    }

    final String clientMobile = order.client_mobile.trim();
    if (clientMobile.isEmpty) {
      Utils.showErrorMessage(context, 'Client mobile number not available');
      return;
    }

    final String invoiceUrl = order.invoice_url.trim();

    if (invoiceUrl.isEmpty) {
      Utils.showErrorMessage(context, 'Invoice URL not found');
      return;
    }

    final String orderNum = order.order_number.isNotEmpty
        ? order.order_number
        : (order.invoice_no.isNotEmpty ? order.invoice_no : '${order.id}');

    // Show loading progress dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final tempDir = await getTemporaryDirectory();
      final String filePath = '${tempDir.path}/Invoice_ORD_$orderNum.pdf';
      final File pdfFile = File(filePath);

      if (await pdfFile.exists()) {
        try {
          await pdfFile.delete();
        } catch (_) {}
      }

      final token = await UserViewModel().getToken();
      final dio = Dio();

      await dio.download(
        invoiceUrl,
        filePath,
        options: Options(
          headers: {
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
            'Accept': 'application/pdf',
          },
          responseType: ResponseType.bytes,
          followRedirects: true,
        ),
      );

      // Dismiss loading dialog
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      if (await pdfFile.exists() && (await pdfFile.length()) > 0) {
        final xFile = XFile(
          pdfFile.path,
          mimeType: 'application/pdf',
          name: 'Invoice_ORD_$orderNum.pdf',
        );
        await Share.shareXFiles(
          [xFile],
          text: 'Invoice for Order #ORD-$orderNum',
          subject: 'Invoice #ORD-$orderNum',
        );
      } else {
        throw Exception('Downloaded PDF file is empty');
      }
    } catch (e) {
      // Dismiss loading dialog if still visible
      if (mounted) {
        try {
          Navigator.of(context, rootNavigator: true).pop();
        } catch (_) {}
      }

      // Fallback: Share text link if PDF download fails
      try {
        String cleanPhone = clientMobile.replaceAll(RegExp(r'[^0-9]'), '');
        if (cleanPhone.length == 10) {
          cleanPhone = '91$cleanPhone';
        }
        final String message = 'Order Invoice (#ORD-$orderNum):\n$invoiceUrl';
        await CustomLauncher.whatsapp(cleanPhone, message: message);
      } catch (err) {
        if (mounted) {
          Utils.showErrorMessage(context, 'Could not share invoice: $err');
        }
      }
    }
  }

  @override
  void initState() {
    super.initState();
    currentOrder = widget.orderData;

    _loadPaymentHistory();

    if (widget.orderData != null && widget.orderData!.order_status.isNotEmpty) {
      final s = widget.orderData!.order_status.trim();

      isOrderCompleted =
          s.toLowerCase() == 'completed' || s.toLowerCase() == 'dispatched';

      String formattedStatus = s.isEmpty
          ? 'Pending'
          : '${s[0].toUpperCase()}${s.substring(1).toLowerCase()}';

      if (formattedStatus == 'Dispatched') {
        formattedStatus = 'Completed';
      }

      if (['Pending', 'Completed'].contains(formattedStatus)) {
        selectedStatus = formattedStatus;
      } else {
        selectedStatus = 'Pending';
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ClientListViewModel>(context, listen: false).clintApi();
      Provider.of<VehicleViewmodel>(context, listen: false).vehicleApi().then((
        _,
      ) {
        if (mounted) {
          final vehicleVM = Provider.of<VehicleViewmodel>(
            context,
            listen: false,
          );
          if (vehicleVM.vehicleList.isNotEmpty && selectedVehicle == null) {
            setState(() {
              if (widget.orderData != null &&
                  widget.orderData!.vehicle_number.isNotEmpty) {
                final match = vehicleVM.vehicleList.firstWhere(
                  (v) =>
                      v.vehicle_number?.toString().trim().toUpperCase() ==
                      widget.orderData!.vehicle_number.trim().toUpperCase(),
                  orElse: () => vehicleVM.vehicleList.first,
                );
                selectedVehicle = match;
              } else {
                selectedVehicle = vehicleVM.vehicleList.first;
              }
            });
          }
        }
      });
    });
  }
  @override
  Widget build(BuildContext context) {
    final vehicleViewModel = Provider.of<VehicleViewmodel>(context);
    final vehicleList = vehicleViewModel.vehicleList;
    if (selectedVehicle == null && vehicleList.isNotEmpty) {
      if (widget.orderData != null &&
          widget.orderData!.vehicle_number.isNotEmpty) {
        selectedVehicle = vehicleList.firstWhere(
          (v) =>
              v.vehicle_number?.toString().trim().toUpperCase() ==
              widget.orderData!.vehicle_number.trim().toUpperCase(),
          orElse: () => vehicleList.first,
        );
      } else {
        selectedVehicle = vehicleList.first;
      }
    }

    final order = currentOrder ?? widget.orderData;

    if (order != null && subTotalController.text.isEmpty && !isEditingAmount) {
      subTotalController.text = order.sub_total.toString();
      transportController.text = order.transport_charge.toString();
      labourController.text = order.labour_charge.toString();
      discountController.text = order.discount.toString();
      totalController.text = order.total_amount.toString();
    }

    String getClientLocation(OrderdsDataModel? o) {
      if (o == null) return 'N/A';
      if (o.client_address.trim().isNotEmpty &&
          o.client_address.trim().toLowerCase() != 'null') {
        return o.client_address.trim();
      }
      try {
        final clientVM = Provider.of<ClientListViewModel>(
          context,
          listen: false,
        );
        final clients = clientVM.clientListModel?.data ?? [];
        final matchedClient = clients.firstWhere(
          (c) =>
              c.id.toString() == o.client_id ||
              c.mobile?.toString() == o.client_mobile,
          orElse: () => clients.isNotEmpty ? clients.first : Data(),
        );
        if (matchedClient.address != null &&
            matchedClient.address.toString().trim().isNotEmpty) {
          return matchedClient.address.toString().trim();
        }
      } catch (_) {}
      return 'N/A';
    }

    String getDeliveryLocation(OrderdsDataModel? o) {
      if (o == null) return 'N/A';
      if (o.delivery_address.trim().isNotEmpty &&
          o.delivery_address.trim().toLowerCase() != 'null') {
        return o.delivery_address.trim();
      }
      if (o.delivery_location.trim().isNotEmpty &&
          o.delivery_location.trim().toLowerCase() != 'null') {
        return o.delivery_location.trim();
      }
      return 'N/A';
    }

    final String clientLocationText = getClientLocation(order);
    final String deliveryLocationText = getDeliveryLocation(order);

    final String orderTimeStr =
        (order != null &&
            order.created_at.isNotEmpty &&
            order.created_at.toLowerCase() != 'null')
        ? order.created_at
        : (order?.order_date ?? '');

    final String displayOrderDate = orderTimeStr.isNotEmpty
        ? _formatDateOnly(orderTimeStr)
        : '-';

    final String displayDeliveryDate =
        order != null && order.delivery_date.isNotEmpty
        ? _formatDateOnly(order.delivery_date)
        : '16 Oct 2026';

    return Scaffold(
      backgroundColor: AppColor.bodybackgroundColor,
      appBar: const ConstantAppBar(
        title: 'Dashboard',
        showBranding: true,
        showBackButton: true,
        logoAsset: 'assets/logo.jpg',
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: Sizes.screenWidth * 0.021,
                vertical: Sizes.screenHeight * 0.012,
              ),
              color: AppColor.lightredbg,
              child: Row(
                children: [
                  _buildHeader(),
                  Spacer(),
                  Container(
                    padding: EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColor.white,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          order != null && order.order_number.isNotEmpty
                              ? 'ORD-${order.order_number}'
                              : 'ORD-2026-0010',
                          style: GoogleFonts.poppins(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: AppColor.black,
                          ),
                        ),
                        Text(
                          displayOrderDate,
                          style: GoogleFonts.poppins(
                            fontSize: 8,
                            color: AppColor.gey,
                          ),
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.005),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: Sizes.screenWidth * 0.021,
                            vertical: Sizes.screenHeight * 0.006,
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.lightyellow,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                selectedStatus,
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: AppColor.yellow,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: Sizes.screenHeight * 0.01),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Sizes.screenWidth * 0.021,
              ),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColor.white38,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColor.grey),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: Sizes.screenHeight * 0.049,
                      width: Sizes.screenWidth * 0.105,
                      decoration: BoxDecoration(
                        color: AppColor.lightredbg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person,
                        size: 30,
                        color: AppColor.stockUnitColor,
                      ),
                    ),
                    SizedBox(width: Sizes.screenWidth * 0.037),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Client Details',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColor.stockTitleColor,
                            ),
                          ),
                          SizedBox(height: Sizes.screenHeight * 0.006),
                          Text(
                            order != null && order.client_name.isNotEmpty
                                ? order.client_name
                                : 'ROYAL BROTHERS GROUP OF COMPANY',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColor.gey,
                            ),
                          ),
                          SizedBox(height: Sizes.screenHeight * 0.006),
                          Row(
                            children: [
                              Icon(Icons.call, size: 18, color: AppColor.gey),
                              SizedBox(width: Sizes.screenWidth * 0.032),
                              Text(
                                order != null && order.client_mobile.isNotEmpty
                                    ? order.client_mobile
                                    : '9685538768',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: AppColor.black,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: Sizes.screenHeight * 0.005),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on,
                                size: 19,
                                color: AppColor.gey,
                              ),
                              SizedBox(width: Sizes.screenWidth * 0.032),
                              Expanded(
                                child: Text(
                                  clientLocationText,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: AppColor.black,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Sizes.screenWidth * 0.027,
                vertical: Sizes.screenHeight * 0.010,
              ),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColor.white38,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColor.grey,
                    width: Sizes.screenWidth * 0.003,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          height: Sizes.screenHeight * 0.047,
                          width: Sizes.screenWidth * 0.095,
                          decoration: BoxDecoration(
                            color: AppColor.lightredbg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.local_shipping,
                            color: AppColor.stockUnitColor,
                            size: 23,
                          ),
                        ),
                        SizedBox(width: Sizes.screenWidth * 0.027),
                        Text(
                          'Delivery Details',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColor.stockUnitColor,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: 50),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Vehicle Number',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: AppColor.gey,
                                  ),
                                ),
                                Text(
                                  order != null &&
                                          order.vehicle_number.isNotEmpty
                                      ? order.vehicle_number
                                      : 'MP532G8604',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColor.black,
                                  ),
                                ),
                                SizedBox(height: Sizes.screenHeight * 0.0025),
                                Text(
                                  'Delivery Date',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: AppColor.gey,
                                  ),
                                ),
                                Text(
                                  displayDeliveryDate,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColor.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          height: Sizes.screenHeight * 0.089,
                          width: Sizes.screenWidth * 0.003,
                          color: AppColor.grey,
                        ),
                        SizedBox(width: Sizes.screenWidth * 0.053),
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Column(
                                children: [
                                  Icon(
                                    Icons.location_on,
                                    color: AppColor.gey,
                                    size: 20,
                                  ),
                                  SizedBox(height: Sizes.screenHeight * 0.023),
                                  Icon(
                                    Icons.call,
                                    color: AppColor.gey,
                                    size: 18,
                                  ),
                                ],
                              ),
                              SizedBox(width: Sizes.screenWidth * 0.021),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Delivery Location',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: AppColor.gey,
                                      ),
                                    ),
                                    Text(
                                      deliveryLocationText,
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColor.black,
                                      ),
                                    ),
                                    SizedBox(
                                      height: Sizes.screenHeight * 0.005,
                                    ),
                                    Text(
                                      "9485974850",
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppColor.black,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Sizes.screenWidth * 0.027,
              ),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColor.white38,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColor.grey,
                    width: Sizes.screenWidth * 0.003,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: Sizes.screenWidth * 0.02,
                        vertical: Sizes.screenHeight * 0.01,
                      ),
                      child: Row(
                        children: [
                          Container(
                            height: Sizes.screenHeight * 0.043,
                            width: Sizes.screenWidth * 0.095,
                            decoration: BoxDecoration(
                              color: AppColor.bgback,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.receipt_long,
                              color: AppColor.stockTitleColor,
                              size: 23,
                            ),
                          ),
                          SizedBox(width: Sizes.screenWidth * 0.027),
                          Text(
                            'Invoice Details',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColor.stockTitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: Sizes.screenHeight * 0.002),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(
                            left: Sizes.screenWidth * 0.1125,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Invoice No.',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: AppColor.gey,
                                ),
                              ),
                              Text(
                                order != null && order.invoice_no.isNotEmpty
                                    ? order.invoice_no
                                    : '10',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: Sizes.screenWidth * 0.027),
                        Container(
                          height: Sizes.screenHeight * 0.039,
                          width: Sizes.screenWidth * 0.003,
                          color: AppColor.grey,
                        ),
                        SizedBox(width: Sizes.screenWidth * 0.030),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.calendar_month,
                              size: 19,
                              color: AppColor.gey,
                            ),
                            SizedBox(width: Sizes.screenWidth * 0.022),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Order Date',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: AppColor.gey,
                                  ),
                                ),
                                Text(
                                  displayOrderDate,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColor.black,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        SizedBox(width: Sizes.screenWidth * 0.020),
                        Container(
                          height: Sizes.screenHeight * 0.039,
                          width: Sizes.screenWidth * 0.003,
                          color: AppColor.grey,
                        ),
                        SizedBox(width: Sizes.screenWidth * 0.020),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.point_of_sale,
                              size: 19,
                              color: AppColor.gey,
                            ),
                            SizedBox(width: Sizes.screenWidth * 0.025),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Order Type',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: AppColor.gey,
                                  ),
                                ),
                                Text(
                                  order != null && order.order_type.isNotEmpty
                                      ? order.order_type
                                      : 'Sales Order',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColor.black,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: Sizes.screenHeight * 0.01),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Sizes.screenWidth * 0.027,
              ),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColor.white38,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColor.grey),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              height: Sizes.screenHeight * 0.047,
                              width: Sizes.screenWidth * 0.095,
                              decoration: BoxDecoration(
                                color: AppColor.bgback,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.view_in_ar,
                                color: AppColor.stockTitleColor,
                                size: 24,
                              ),
                            ),
                            SizedBox(width: Sizes.screenWidth * 0.027),
                            Text(
                              'Product Details',
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColor.stockTitleColor,
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: () async {
                            final targetOrder = currentOrder ?? order;

                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EditproductDetails(
                                  orderData: targetOrder,
                                ),
                              ),
                            );

                            if (result != null && result != false && mounted) {
                              if (result is Map<String, dynamic> && targetOrder != null) {
                                List<OrderItemsModel> updatedOrderItems = [];
                                if (result['items'] is List) {
                                  int idx = 1;
                                  for (var itemMap in (result['items'] as List)) {
                                    if (itemMap is Map) {
                                      updatedOrderItems.add(
                                        OrderItemsModel(
                                          id: idx++,
                                          order_id: targetOrder.id.toString(),
                                          product_id: itemMap['product_id']?.toString() ?? '1',
                                          product_name: itemMap['product_name']?.toString() ?? 'Product',
                                          product_sku: itemMap['product_sku']?.toString() ?? 'RB-001',
                                          dimensions: itemMap['dimensions']?.toString() ?? '230 × 110 × 70 mm',
                                          colour: itemMap['colour']?.toString() ?? 'Red',
                                          quantity: itemMap['quantity']?.toString() ?? '0',
                                          rate: itemMap['rate']?.toString() ?? '0',
                                          amount: (itemMap['amount'] != null)
                                              ? itemMap['amount'].toString()
                                              : ((double.tryParse(itemMap['quantity']?.toString() ?? '0') ?? 0) *
                                                      (double.tryParse(itemMap['rate']?.toString() ?? '0') ?? 0))
                                                  .toStringAsFixed(2),
                                          created_at: targetOrder.created_at,
                                          updated_at: DateTime.now().toIso8601String(),
                                          image_url: targetOrder.primary_item?.image_url ?? '',
                                        ),
                                      );
                                    }
                                  }
                                }

                                final newSubTotal = result['sub_total']?.toString() ?? targetOrder.sub_total;
                                final newTransport = result['transport_charge']?.toString() ?? targetOrder.transport_charge;
                                final newLabour = result['labour_charge']?.toString() ?? targetOrder.labour_charge;
                                final newDiscount = result['discount']?.toString() ?? targetOrder.discount;
                                final newTotal = result['total_amount']?.toString() ?? targetOrder.total_amount;
                                final newAdvance = result['advance_amount']?.toString() ?? targetOrder.advance_amount;
                                final newAddress = result['delivery_address']?.toString() ?? targetOrder.delivery_address;
                                final newVehicle = result['vehicle_number']?.toString() ?? targetOrder.vehicle_number;
                                final newDate = result['delivery_date']?.toString() ?? targetOrder.delivery_date;

                                setState(() {
                                  currentOrder = OrderdsDataModel(
                                    id: targetOrder.id,
                                    order_number: targetOrder.order_number,
                                    invoice_no: targetOrder.invoice_no,
                                    client_id: result['client_id']?.toString() ?? targetOrder.client_id,
                                    client_name: targetOrder.client_name,
                                    client_mobile: result['client_mobile']?.toString() ?? targetOrder.client_mobile,
                                    client_address: targetOrder.client_address,
                                    delivery_address: newAddress,
                                    delivery_location: newAddress,
                                    delivery_date: newDate,
                                    vehicle_number: newVehicle,
                                    order_type: targetOrder.order_type,
                                    order_status: targetOrder.order_status,
                                    dispatch_status: targetOrder.dispatch_status,
                                    sub_total: newSubTotal,
                                    transport_charge: newTransport,
                                    labour_charge: newLabour,
                                    discount: newDiscount,
                                    total_amount: newTotal,
                                    advance_amount: newAdvance,
                                    amount_paid: targetOrder.amount_paid,
                                    remaining_balance: ((double.tryParse(newTotal) ?? 0) - (double.tryParse(targetOrder.amount_paid) ?? 0)).toStringAsFixed(2),
                                    payment_mode: targetOrder.payment_mode,
                                    order_date: targetOrder.order_date,
                                    notes: targetOrder.notes,
                                    created_at: targetOrder.created_at,
                                    updated_at: DateTime.now().toIso8601String(),
                                    payment_status: targetOrder.payment_status,
                                    total_pieces: targetOrder.total_pieces,
                                    amount_in_words: targetOrder.amount_in_words,
                                    invoice_url: targetOrder.invoice_url,
                                    items: updatedOrderItems.isNotEmpty ? updatedOrderItems : targetOrder.items,
                                    primary_item: updatedOrderItems.isNotEmpty ? updatedOrderItems.first : targetOrder.primary_item,
                                    payments: targetOrder.payments,
                                  );

                                  subTotalController.text = newSubTotal;
                                  transportController.text = newTransport;
                                  labourController.text = newLabour;
                                  discountController.text = newDiscount;
                                  totalController.text = newTotal;
                                });
                              }
                              await _refreshOrderDetails();
                            }
                          },
                          child: Row(
                            children: [
                              Icon(
                                Icons.edit,
                                size: 15,
                                color: AppColor.stockTitleColor,
                              ),
                              SizedBox(width: Sizes.screenWidth * 0.01),
                              Text(
                                'Edit',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.stockTitleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: Sizes.screenHeight * 0.012),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Table(
                        defaultVerticalAlignment:
                            TableCellVerticalAlignment.middle,
                        border: TableBorder.all(
                          color: AppColor.grey,
                          width: Sizes.screenWidth * 0.0019,
                        ),
                        columnWidths: const {
                          0: FixedColumnWidth(30),
                          1: FixedColumnWidth(155),
                          2: FixedColumnWidth(75),
                          3: FixedColumnWidth(55),
                          4: FixedColumnWidth(60),
                          5: FixedColumnWidth(65),
                          6: FixedColumnWidth(75),
                        },
                        children: [
                          TableRow(
                            decoration: BoxDecoration(
                              color: AppColor.bgbacklight,
                            ),
                            children:
                                [
                                  '#',
                                  'Product',
                                  'Size',
                                  'Colour',
                                  'Quantity',
                                  'Rate (₹)',
                                  'Amount (₹)',
                                ].map((heading) {
                                  return Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: Sizes.screenWidth * 0.011,
                                      vertical: Sizes.screenHeight * 0.010,
                                    ),
                                    child: Text(
                                      heading,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.poppins(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: AppColor.stockTitleColor,
                                      ),
                                    ),
                                  );
                                }).toList(),
                          ),
                          if (order != null && order.items.isNotEmpty)
                            ...order.items.asMap().entries.map((entry) {
                              final index = entry.key;
                              final item = entry.value;
                              final String itemImage = item.image_url.isNotEmpty
                                  ? item.image_url
                                  : (order.primary_item?.image_url ?? '');
                              return TableRow(
                                children: [
                                  _productCell('${index + 1}'),
                                  isProductEditing && index < productNameControllers.length
                                      ? _editableProductCell(productNameControllers[index])
                                      : Padding(
                                          padding: EdgeInsets.all(5),
                                          child: Row(
                                            children: [
                                              SizedBox(
                                                height: Sizes.screenHeight * 0.042,
                                                width: Sizes.screenWidth * 0.17,
                                                child: _buildProductImage(itemImage),
                                              ),
                                              SizedBox(
                                                width: Sizes.screenWidth * 0.013,
                                              ),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      item.product_name,
                                                      style: GoogleFonts.poppins(
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.w600,
                                                        color: AppColor.black,
                                                      ),
                                                    ),
                                                    Text(
                                                      'Code: ${item.product_sku.isNotEmpty ? item.product_sku : 'RB-001'}',
                                                      style: GoogleFonts.poppins(
                                                        fontSize: 9,
                                                        color: Colors.grey.shade600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                  isProductEditing && index < sizeControllers.length
                                      ? _editableProductCell(sizeControllers[index])
                                      : _productCell(
                                          item.dimensions.isNotEmpty
                                              ? item.dimensions
                                              : '-',
                                        ),
                                  isProductEditing && index < colourControllers.length
                                      ? _editableProductCell(colourControllers[index])
                                      : _productCell(
                                          item.colour.isNotEmpty ? item.colour : '-',
                                        ),
                                  isProductEditing && index < quantityControllers.length
                                      ? _editableProductCell(quantityControllers[index])
                                      : _productCell('${item.quantity} pcs'),
                                  isProductEditing && index < rateControllers.length
                                      ? _editableProductCell(rateControllers[index])
                                      : _productCell(item.rate),
                                  _productCell(item.amount),
                                ],
                              );
                            })
                          else
                            TableRow(
                              children: [
                                _productCell('1'),
                                Padding(
                                  padding: EdgeInsets.all(5),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        height: Sizes.screenHeight * 0.042,
                                        width: Sizes.screenWidth * 0.17,
                                        child: _buildProductImage(
                                          order?.primary_item?.image_url ?? '',
                                        ),
                                      ),
                                      SizedBox(
                                        width: Sizes.screenWidth * 0.013,
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              order
                                                          ?.primary_item
                                                          ?.product_name
                                                          .isNotEmpty ==
                                                      true
                                                  ? order!
                                                        .primary_item!
                                                        .product_name
                                                  : 'Red Bricks\n(Standard)',
                                              style: GoogleFonts.poppins(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: AppColor.black,
                                              ),
                                            ),
                                            Text(
                                              'Code: ${order?.primary_item?.product_sku.isNotEmpty == true ? order!.primary_item!.product_sku : 'RB-001'}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 9,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _productCell(
                                  order?.primary_item?.dimensions.isNotEmpty ==
                                          true
                                      ? order!.primary_item!.dimensions
                                      : '230 × 110 ×\n70 mm',
                                ),
                                _productCell(
                                  order?.primary_item?.colour.isNotEmpty == true
                                      ? order!.primary_item!.colour
                                      : 'Red',
                                ),
                                _productCell(
                                  order?.primary_item?.quantity.isNotEmpty ==
                                          true
                                      ? '${order!.primary_item!.quantity} pcs'
                                      : '3,000\npcs',
                                ),
                                _productCell(
                                  order?.primary_item?.rate.isNotEmpty == true
                                      ? order!.primary_item!.rate
                                      : '5.00',
                                ),
                                _productCell(
                                  order?.primary_item?.amount.isNotEmpty == true
                                      ? order!.primary_item!.amount
                                      : '15,000.00',
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: Sizes.screenHeight * 0.01),
            isEditingAmount
                ? Container(
              margin: EdgeInsets.symmetric(
                horizontal: Sizes.screenWidth * 0.025,
                vertical: Sizes.screenHeight * 0.006,
              ),
                    padding:  EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color:  Color(0xFFFFFBF7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color:  Color(0xFFF5EDE6)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  height: Sizes.screenHeight * 0.047,
                                  width: Sizes.screenWidth * 0.095,
                                  decoration: BoxDecoration(
                                    color: Color(0xFFFCEAE5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.calculate,
                                    size: 23,
                                    color: Color(0xFF702B1C),
                                  ),
                                ),
                                SizedBox(width: Sizes.screenWidth * 0.025),
                                Text(
                                  'Edit Amount Details',
                                  style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF702B1C),
                                  ),
                                ),
                              ],
                            ),
                            IconButton(
                              icon:  Icon(Icons.close, color: Colors.grey),
                              onPressed: () {
                                setState(() {
                                  isEditingAmount = false;
                                });
                              },
                            ),
                          ],
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.012),
                        _buildEditAmountField(
                          'Sub Total',
                          subTotalController,
                          onChanged: _recalculateTotal,
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.01),
                        _buildEditAmountField(
                          'Transport Charge',
                          transportController,
                          onChanged: _recalculateTotal,
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.01),
                        _buildEditAmountField(
                          'Labour Charge',
                          labourController,
                          onChanged: _recalculateTotal,
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.01),
                        _buildEditAmountField(
                          'Discount',
                          discountController,
                          onChanged: _recalculateTotal,
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.01),
                        _buildEditAmountField(
                          'Total Amount',
                          totalController,
                          readOnly: true,
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.015),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  isEditingAmount = false;
                                });
                              },
                              child: Text(
                                'Cancel',
                                style: GoogleFonts.poppins(color: AppColor.gey),
                              ),
                            ),
                            SizedBox(width: Sizes.screenWidth * 0.02),
                            CustomButton(
                              text: 'Update Details',
                              height: Sizes.screenHeight * 0.047,
                              width: Sizes.screenWidth * 0.325,
                              fontSize: 13,
                              isLoading: isUpdatingAmount,
                              loadingText: 'Updating...',
                              backgroundColor: Color(0xFF702B1C),
                              textColor: Colors.white,
                              borderRadius: 8,
                              onPressed: isUpdatingAmount
                                  ? null
                                  : () {
                                      if (order != null) {
                                        saveAmountDetails(order);
                                      }
                                    },
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                : CustomAmountPaymentCard(
                    icon: Icons.calculate,
                    title: 'Amount Details',
                    onEdit: () {
                      setState(() {
                        isEditingAmount = true;
                        if (order != null) {
                          subTotalController.text = order.sub_total;
                          transportController.text = order.transport_charge;
                          labourController.text = order.labour_charge;
                          discountController.text = order.discount;
                          totalController.text = order.total_amount;
                        }
                      });
                    },
                    details: [
                      {
                        'label': 'Sub Total',
                        'value':
                            '₹ ${order != null && order.sub_total.isNotEmpty ? order.sub_total : '15,000.00'}',
                      },
                      {
                        'label': 'Transport Charge',
                        'value':
                            '₹ ${order != null && order.transport_charge.isNotEmpty ? order.transport_charge : '4,100.00'}',
                      },
                      {
                        'label': 'Labour Charge',
                        'value':
                            '₹ ${order != null && order.labour_charge.isNotEmpty ? order.labour_charge : '900.00'}',
                      },
                      {
                        'label': 'Discount',
                        'value':
                            '₹ ${order != null && order.discount.isNotEmpty ? order.discount : '900.00'}',
                      },
                      {
                        'label': 'Total Amount',
                        'value':
                            '₹ ${order != null && order.total_amount.isNotEmpty ? order.total_amount : '20,000.00'}',
                        'highlight': 'true',
                      },
                    ],
                    showFooter: true,
                    footerTitle: 'Amount In Words',
                    footerValue:
                        order != null && order.amount_in_words.isNotEmpty
                        ? order.amount_in_words
                        : 'Twenty Thousand Rupees only',
                  ),
            CustomAmountPaymentCard(
              icon: Icons.account_balance_wallet,
              title: 'Payment Details',
              details: [
                {
                  'label': 'Total Amount',
                  'value':
                      '₹ ${order != null && order.total_amount.isNotEmpty ? order.total_amount : '20,000.00'}',
                },
                {
                  'label': 'Advance Amount',
                  'value':
                      '₹ ${order != null && order.advance_amount.isNotEmpty ? order.advance_amount : '0.00'}',
                },
                {
                  'label': 'Amount Paid',
                  'value':
                      '₹ ${order != null && order.amount_paid.isNotEmpty ? order.amount_paid : '0.00'}',
                },
                {
                  'label': 'Remaining Balance',
                  'value':
                      '₹ ${order != null && order.remaining_balance.isNotEmpty ? order.remaining_balance : '20,000.00'}',
                  'highlight': 'true',
                },
                {
                  'label': 'Payment Mode',
                  'value': order != null && order.payment_mode.isNotEmpty
                      ? order.payment_mode
                      : 'Credit',
                },
              ],
            ),
            Container(
              width: double.infinity,
              margin: EdgeInsets.symmetric(horizontal: 10),
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white38,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColor.grey),
              ),
              child: Column(
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        isPaymentExpanded = !isPaymentExpanded;
                      });
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Payment History',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColor.stockAmountColor,
                          ),
                        ),

                        Icon(
                          isPaymentExpanded
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          color: Color(0xFF782A17),
                          size: 22,
                        ),
                      ],
                    ),
                  ),

                  if (isPaymentExpanded) ...[
                    SizedBox(height: Sizes.screenHeight * 0.012),

                    LayoutBuilder(
                      builder: (context, constraints) {
                        double width = constraints.maxWidth;

                        return Column(
                          children: [
                            Container(
                              color: Color(0xFFF7F7F7),
                              padding: EdgeInsets.symmetric(
                                vertical: Sizes.screenHeight * 0.01,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: width * 0.25,
                                    child: Padding(
                                      padding: EdgeInsets.only(left: 8),
                                      child: Text(
                                        'Date',
                                        style: GoogleFonts.poppins(fontSize: 9),
                                      ),
                                    ),
                                  ),

                                  SizedBox(
                                    width: width * 0.18,
                                    child: Text(
                                      'Amount',
                                      style: GoogleFonts.poppins(fontSize: 9),
                                    ),
                                  ),

                                  SizedBox(
                                    width: width * 0.14,
                                    child: Text(
                                      'Mode',
                                      style: GoogleFonts.poppins(fontSize: 9),
                                    ),
                                  ),

                                  SizedBox(
                                    width: width * 0.20,
                                    child: Text(
                                      'Notes',
                                      style: GoogleFonts.poppins(fontSize: 9),
                                    ),
                                  ),

                                  SizedBox(
                                    width: width * 0.23,
                                    child: Text(
                                      'Added By',
                                      maxLines: 1,
                                      style: GoogleFonts.poppins(fontSize: 9),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            Divider(height: 1),
                            if (paymentHistoryList.isEmpty)
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: Sizes.screenHeight * 0.017,
                                ),
                                child: Center(
                                  child: Text(
                                    'No payment history available',
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      color: AppColor.gey,
                                    ),
                                  ),
                                ),
                              )
                            else
                              ...paymentHistoryList.asMap().entries.map((
                                entry,
                              ) {
                                final item = entry.value;
                                final bool isLast =
                                    entry.key == paymentHistoryList.length - 1;
                                String displayDate = item.date;
                                if (displayDate.contains('T') ||
                                    displayDate.contains('-')) {
                                  displayDate = _formatDateOnly(displayDate);
                                }
                                if (displayDate.isEmpty) displayDate = '-';

                                return Column(
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: Sizes.screenHeight * 0.01,
                                      ),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: width * 0.25,
                                            child: Padding(
                                              padding: EdgeInsets.only(
                                                left:
                                                    Sizes.screenWidth * 0.0125,
                                              ),
                                              child: Text(
                                                displayDate,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 9,
                                                ),
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: width * 0.18,
                                            child: Text(
                                              '₹ ${item.amount}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: width * 0.14,
                                            child: Text(
                                              item.mode.isNotEmpty
                                                  ? item.mode
                                                  : 'Cash',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                fontSize: 9,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: width * 0.20,
                                            child: Text(
                                              item.notes.isNotEmpty
                                                  ? item.notes
                                                  : '-',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                fontSize: 9,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: width * 0.23,
                                            child: Text(
                                              item.addedBy.isNotEmpty
                                                  ? item.addedBy
                                                  : 'Admin',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                fontSize: 9,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!isLast)
                                      Divider(
                                        height: Sizes.screenHeight * 0.0012,
                                      ),
                                  ],
                                );
                              }).toList(),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            if (!isOrderCompleted) ...[
              SizedBox(height: Sizes.screenHeight * 0.012),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: Sizes.screenWidth * 0.025,
                ),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColor.bgbacklight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColor.grey),
                  ),

                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            height: Sizes.screenHeight * 0.043,
                            width: Sizes.screenWidth * 0.09,
                            decoration: BoxDecoration(
                              color: AppColor.bgbacklight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.receipt_long,
                              color: AppColor.stockAmountColor,
                              size: 20,
                            ),
                          ),
                          SizedBox(width: Sizes.screenWidth * 0.025),
                          Expanded(
                            child: Text(
                              'Order Payment',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColor.stockAmountColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: Sizes.screenHeight * 0.015),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Payment Amount',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: AppColor.stockTitleColor,
                                  ),
                                ),
                                SizedBox(height: Sizes.screenHeight * 0.006),
                                AppTextField(
                                  controller: amountPaidController,
                                  hintText: 'Enter Amount',
                                  keyboardType: TextInputType.number,
                                  hintFontSize: 13,
                                  height: Sizes.screenHeight * 0.045,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: Sizes.screenWidth * 0.025),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Payment Mode',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: AppColor.stockAmountColor,
                                  ),
                                ),
                                SizedBox(height: Sizes.screenHeight * 0.006),
                                Container(
                                  height: Sizes.screenHeight * 0.043,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: Sizes.screenWidth * 0.02,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColor.white,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: AppColor.grey),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      isExpanded: true,
                                      value: selectedPaymentMode,

                                      icon: Icon(
                                        Icons.keyboard_arrow_down,
                                        size: 18,
                                        color: AppColor.black,
                                      ),

                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: Colors.black87,
                                      ),
                                      items: ['Cash', 'Online'].map((value) {
                                        return DropdownMenuItem<String>(
                                          value: value,
                                          child: Text(
                                            value,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        );
                                      }).toList(),

                                      onChanged: (value) {
                                        if (value != null) {
                                          setState(() {
                                            selectedPaymentMode = value;
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: Sizes.screenHeight * 0.015),
                      CustomButton(
                        text: 'Payment Received',
                        height: Sizes.screenHeight * 0.043,
                        fontWeight: FontWeight.w500,
                        isLoading: Provider.of<ReceivePaymentViewModel>(context)
                            .loading,
                        onPressed: () async {
                          await receivePaymentApi();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],

            SizedBox(height: Sizes.screenHeight * 0.005),
            Container(
              width: double.infinity,
              margin: EdgeInsets.symmetric(
                horizontal: Sizes.screenWidth * 0.027,
                vertical: Sizes.screenHeight * 0.006,
              ),
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColor.white38,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColor.grey),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        height: Sizes.screenHeight * 0.044,
                        width: Sizes.screenWidth * 0.09,
                        decoration: BoxDecoration(
                          color: AppColor.bgback,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.receipt_long,
                          color: AppColor.stockTitleColor,
                          size: 22,
                        ),
                      ),
                      SizedBox(width: Sizes.screenWidth * 0.024),
                      Expanded(
                        child: Text(
                          isOrderCompleted
                              ? 'Payment Status'
                              : 'Update Order Status',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColor.stockTitleColor,
                          ),
                        ),
                      ),
                      if (!isOrderCompleted)
                        Container(
                          height: Sizes.screenHeight * 0.047,
                          padding: EdgeInsets.symmetric(
                            horizontal: Sizes.screenWidth * 0.021,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColor.grey),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedStatus,
                              icon: Icon(
                                Icons.keyboard_arrow_down,
                                color: AppColor.black,
                                size: 20,
                              ),
                              items: ['Pending', 'Completed'].map((status) {
                                return DropdownMenuItem(
                                  value: status,
                                  child: Row(
                                    children: [
                                      Icon(
                                        status == 'Pending'
                                            ? Icons.access_time
                                            : Icons.check_circle,
                                        color: status == 'Pending'
                                            ? AppColor.yellow
                                            : Colors.green,
                                        size: 17,
                                      ),
                                      SizedBox(
                                        width: Sizes.screenWidth * 0.019,
                                      ),
                                      Text(
                                        status,
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: status == 'Pending'
                                              ? AppColor.yellow
                                              : Colors.green,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    selectedStatus = value;
                                  });
                                }
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: Sizes.screenHeight * 0.012),
                  if (isOrderCompleted) ...[
                    SizedBox(height: Sizes.screenHeight * 0.008),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Amount Paid',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppColor.gey,
                                ),
                              ),
                              SizedBox(height: Sizes.screenHeight * 0.008),
                              AppTextField(
                                controller: amountPaidController,
                                hintText: 'Enter Amount',
                                keyboardType: TextInputType.number,
                                hintFontSize: 13,
                                height: Sizes.screenHeight * 0.045,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: Sizes.screenWidth * 0.025),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Payment Mode',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppColor.gey,
                                ),
                              ),
                              SizedBox(height: Sizes.screenHeight * 0.005),
                              Container(
                                height: Sizes.screenHeight * 0.043,
                                padding: EdgeInsets.symmetric(
                                  horizontal: Sizes.screenWidth * 0.015,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColor.grey),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value: selectedPaymentMode,
                                    items: ['Cash', 'UPI', 'Online'].map((
                                      mode,
                                    ) {
                                      return DropdownMenuItem(
                                        value: mode,
                                        child: Text(
                                          mode,
                                          style: GoogleFonts.poppins(
                                            fontSize: 10,
                                            color: AppColor.black,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      if (value != null) {
                                        setState(() {
                                          selectedPaymentMode = value;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: Sizes.screenHeight * 0.008),
                  Row(
                    children: [
                      Container(
                        height: Sizes.screenHeight * 0.049,
                        width: Sizes.screenHeight * 0.049,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColor.grey),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.share,
                            color: AppColor.black87,
                            size: 20,
                          ),
                          onPressed: () {
                            _shareInvoice(order);
                          },
                        ),
                      ),

                      SizedBox(width: Sizes.screenWidth * 0.025),

                      Expanded(
                        child: CustomButton(
                          text: isOrderCompleted
                              ? 'Payment Received'
                              : 'Update Status',

                          height: Sizes.screenHeight * 0.049,
                          fontWeight: FontWeight.w500,

                          isLoading: isOrderCompleted
                              ? Provider.of<ReceivePaymentViewModel>(context)
                                    .loading
                              : Provider.of<UpdateOrderViewModel>(context)
                                    .loading,

                          onPressed: () async {
                            if (order == null) return;

                            if (isOrderCompleted) {
                              await receivePaymentApi();
                            } else {
                              Map<String, dynamic> data = {
                                "order_id": order.id.toString(),
                                "order_status": selectedStatus,
                                "dispatch_status": "Completed on 06 Nov",
                                "vehicle_number":
                                    selectedVehicle?.vehicle_number ?? '',
                                "payment_option": 2,
                                "amount_paid":
                                    int.tryParse(order.amount_paid) ?? 0,
                              };

                              bool success =
                                  await Provider.of<UpdateOrderViewModel>(
                                    context,
                                    listen: false,
                                  ).updateOrderApi(order.id.toString(), data);

                              if (context.mounted) {
                                if (success) {
                                  setState(() {
                                    if (selectedStatus.toLowerCase() ==
                                        'completed') {
                                      isOrderCompleted = true;
                                    }
                                  });

                                  Provider.of<OrdersListViewModel>(
                                    context,
                                    listen: false,
                                  ).OrdersApi();

                                  Utils.showSuccessMessage(
                                    context,
                                    'Order Status Updated Successfully!',
                                  );
                                } else {
                                  Utils.showErrorMessage(
                                    context,
                                    'Order Status Update Failed',
                                  );
                                }
                              }
                            }
                          },
                        ),
                      ),
                      SizedBox(width: Sizes.screenWidth * 0.020),
                      Container(
                        height: Sizes.screenHeight * 0.049,
                        child: CustomButton(
                          text: 'View',
                          height: Sizes.screenHeight * 0.049,
                          width: Sizes.screenWidth * 0.22,
                          fontWeight: FontWeight.w500,
                          textColor: AppColor.black,
                          backgroundColor: AppColor.white,
                          onPressed: () async {
                            final order = currentOrder ?? widget.orderData;
                            if (order == null) {
                              Utils.showErrorMessage(
                                context,
                                'Order details not available',
                              );
                              return;
                            }
                            final String invoiceUrl = order.invoice_url.trim();
                            if (invoiceUrl.isEmpty) {
                              Utils.showErrorMessage(
                                context,
                                'Invoice URL not found',
                              );
                              return;
                            }
                            try {
                              await CustomLauncher.website(invoiceUrl);
                            } catch (e) {
                              if (!mounted) return;
                              Utils.showErrorMessage(
                                context,
                                'Could not open invoice: $e',
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: Sizes.screenHeight * 0.025),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _editableProductCell(
    TextEditingController controller, {
    TextAlign textAlign = TextAlign.center,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: TextField(
        controller: controller,
        textAlign: textAlign,
        keyboardType: TextInputType.text,
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: AppColor.black,
        ),
        decoration:  InputDecoration(
          contentPadding: EdgeInsets.zero,
          isDense: true,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildProductImage(String imageUrl) {
    final String image = imageUrl.trim();
    if (image.startsWith('http://') || image.startsWith('https://')) {
      return Image.network(
        image,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Image.asset('assets/bricks.jpg', fit: BoxFit.contain);
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: SizedBox(
              height: Sizes.screenHeight * 0.02,
              width: Sizes.screenWidth * 0.04,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: AppColor.stockAmountColor,
              ),
            ),
          );
        },
      );
    } else if (image.isNotEmpty) {
      return Image.asset(
        image,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Image.asset('assets/bricks.jpg', fit: BoxFit.contain);
        },
      );
    }
    return Image.asset('assets/bricks.jpg', fit: BoxFit.contain);
  }

  Widget _productCell(String text) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: Sizes.screenWidth * 0.008,
        vertical: Sizes.screenHeight * 0.012,
      ),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(fontSize: 10, color: AppColor.black),
        ),
      ),
    );
  }


  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: Sizes.screenHeight * 0.010,
        vertical: Sizes.screenHeight * 0.010,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: Sizes.screenWidth * 0.010),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Order Details',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColor.stockAmountColor,
                  ),
                ),
                Text(
                  'Order information and status',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: AppColor.gey,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

}

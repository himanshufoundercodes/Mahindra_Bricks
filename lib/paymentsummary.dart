import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'Constant/Constant_Appbar.dart';
import 'Constant/Constant_Color.dart';
import 'Constant/Constant_attendence_card.dart';
import 'Constant/Constantrangecalender.dart';
import 'Constant/Sizes.dart';
import 'Constant/constant_dateformatter.dart';
import 'viewmodel/labourpayoutview_model.dart';
import 'viewmodel/paymenthistoryview_model.dart';

class PaymentsummaryDetailsPage extends StatefulWidget {
  final dynamic labourData;
  final dynamic labourId;

  const PaymentsummaryDetailsPage({
    super.key,
    this.labourData,
    this.labourId,
  });

  @override
  State<PaymentsummaryDetailsPage> createState() =>
      _PaymentsummaryDetailsPageState();
}

class _PaymentsummaryDetailsPageState extends State<PaymentsummaryDetailsPage> {
  DateTime? fromDate;
  DateTime? toDate;
  bool isRange = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    fromDate = DateTime(now.year, now.month, 1);
    toDate = now;
    isRange = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      applyDateFilter();
      Provider.of<PaymentHistoryViewModel>(context, listen: false)
          .labourPayoutHistoryApi(labourId: widget.labourId);
    });
  }

  void openCalendar() {
    showCustomCalendar(
      context: context,
      initialDate: fromDate ?? DateTime.now(),
      initialFromDate: isRange ? fromDate : null,
      initialToDate: isRange ? toDate : null,
      onApply: (from, to, range) {
        setState(() {
          fromDate = from;
          toDate = to;
          isRange = range;
        });
        applyDateFilter();
      },
    );
  }

  String formatDate(DateTime? date) {
    if (date == null) {
      return 'Select Date';
    }
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  void applyDateFilter() {
    if (fromDate == null) return;
    if (isRange && toDate == null) return;

    final payoutVM = Provider.of<LabourpayoutViewModel>(context, listen: false);
    payoutVM.LabourpayoutApi(startDate: fromDate, endDate: toDate);

    Provider.of<PaymentHistoryViewModel>(context, listen: false)
        .labourPayoutHistoryApi(labourId: widget.labourId);
  }

  @override
  Widget build(BuildContext context) {
    final payoutVM = Provider.of<LabourpayoutViewModel>(context);
    final paymentHistoryVM = Provider.of<PaymentHistoryViewModel>(context);

    final model = payoutVM.labourpayoutModel;
    final allWorkers = model?.workers ?? [];
    final workers = widget.labourId != null
        ? allWorkers.where((w) => w.labourId.toString() == widget.labourId.toString()).toList()
        : allWorkers;

    int calcPayable = 0;
    int calcPaid = 0;
    int calcRemaining = 0;
    for (var w in workers) {
      calcPayable += w.payableAmount;
      calcPaid += w.paidAmount;
      calcRemaining += w.remainingAmount;
    }

    final allHistoryList = paymentHistoryVM.paymentHistoryModel?.data ?? [];
    List<dynamic> filteredHistoryList = [];
    for (var item in allHistoryList) {
      DateTime? pDate = DataFormatter.parseDate(item.paymentDate);
      if (pDate != null && fromDate != null) {
        DateTime normPDate = DateTime(pDate.year, pDate.month, pDate.day);
        DateTime normFrom = DateTime(fromDate!.year, fromDate!.month, fromDate!.day);
        DateTime normTo = toDate != null
            ? DateTime(toDate!.year, toDate!.month, toDate!.day)
            : normFrom;

        if (!normPDate.isBefore(normFrom) && !normPDate.isAfter(normTo)) {
          filteredHistoryList.add(item);
        }
      } else if (fromDate == null) {
        filteredHistoryList.add(item);
      }
    }

    filteredHistoryList.sort((a, b) {
      DateTime? dateA = DataFormatter.parseDate(a.paymentDate);
      DateTime? dateB = DataFormatter.parseDate(b.paymentDate);
      if (dateA == null || dateB == null) return 0;
      return dateB.compareTo(dateA);
    });

    int calculatedPaid = 0;
    for (var item in filteredHistoryList) {
      double amt = double.tryParse(item.amount?.toString() ?? '0') ?? 0;
      calculatedPaid += amt.toInt();
    }

    final String totalEarnedVal = calcPayable.toString();
    final String totalPaidVal = filteredHistoryList.isNotEmpty ? calculatedPaid.toString() : calcPaid.toString();
    final int finalRemaining = calcPayable - (filteredHistoryList.isNotEmpty ? calculatedPaid : calcPaid);
    final String remainingVal = finalRemaining >= 0 ? finalRemaining.toString() : calcRemaining.toString();

    final String name = widget.labourData?.name ?? 'Labour Payout Summary';
    final String code = widget.labourData?.labourCode ?? (widget.labourId != null ? 'LAB-${widget.labourId}' : 'LAB-ALL');

    return Scaffold(
      backgroundColor: AppColor.bodybackgroundColor,
      appBar: const ConstantAppBar(
        title: 'Dashboard',
        showBranding: true,
        showBackButton: true,
        logoAsset: 'assets/logo.jpg',
      ),
      body: payoutVM.loading || paymentHistoryVM.loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  _buildHeader(),
                  Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: Sizes.screenWidth * 0.025,
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: Sizes.screenWidth * 0.020,
                      vertical: Sizes.screenHeight * 0.008,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.bgbacklight,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: Colors.white38,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          height: Sizes.screenHeight * 0.040,
                          width: Sizes.screenHeight * 0.040,
                          decoration: BoxDecoration(
                            color: AppColor.bgback,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.person,
                            color: AppColor.stockUnitColor,
                            size: Sizes.screenHeight * 0.030,
                          ),
                        ),
                        SizedBox(width: Sizes.screenWidth * 0.025),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: GoogleFonts.poppins(
                                color: AppColor.stockUnitColor,
                                fontSize: Sizes.screenWidth * 0.038,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              code,
                              style: GoogleFonts.poppins(
                                color: AppColor.gey,
                                fontSize: Sizes.screenWidth * 0.030,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: Sizes.screenHeight * 0.012),
                  Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: Sizes.screenWidth * 0.025,
                    ),
                    padding: EdgeInsets.all(
                      Sizes.screenWidth * 0.018,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.bgbacklight,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: Colors.white38,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: Sizes.screenWidth * 0.018,
                            vertical: Sizes.screenHeight * 0.006,
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.white38,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_month,
                                color: AppColor.stockUnitColor,
                                size: Sizes.screenHeight * 0.025,
                              ),
                              SizedBox(width: Sizes.screenWidth * 0.020),
                              Text(
                                'Date Range',
                                style: GoogleFonts.poppins(
                                  color: AppColor.stockUnitColor,
                                  fontSize: Sizes.screenWidth * 0.033,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.010),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  openCalendar();
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: Sizes.screenWidth * 0.025,
                                    vertical: Sizes.screenHeight * 0.010,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColor.grey,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.calendar_month,
                                        color: AppColor.stockUnitColor,
                                        size: Sizes.screenHeight * 0.023,
                                      ),
                                      SizedBox(
                                        width: Sizes.screenWidth * 0.020,
                                      ),
                                      Expanded(
                                        child: Text(
                                          fromDate == null
                                              ? 'Select Date'
                                              : isRange
                                              ? '${formatDate(fromDate)} - ${formatDate(toDate)}'
                                              : formatDate(fromDate),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                            color: AppColor.gey,
                                            fontSize: Sizes.screenWidth * 0.032,
                                          ),
                                        ),
                                      ),
                                       Icon(
                                        Icons.keyboard_arrow_down,
                                        color: Colors.black87,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: Sizes.screenWidth * 0.020),
                            GestureDetector(
                              onTap: () {
                                applyDateFilter();
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: Sizes.screenWidth * 0.035,
                                  vertical: Sizes.screenHeight * 0.010,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColor.stockUnitColor,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.search,
                                      color: Colors.white,
                                      size: Sizes.screenHeight * 0.025,
                                    ),
                                    SizedBox(
                                      width: Sizes.screenWidth * 0.012,
                                    ),
                                    Text(
                                      'Apply',
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: Sizes.screenWidth * 0.033,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: Sizes.screenHeight * 0.012),
                  Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: Sizes.screenWidth * 0.022,
                    ),
                    padding:  EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColor.white38,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColor.grey,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: Sizes.screenWidth * 0.029,
                            vertical: Sizes.screenHeight * 0.008,
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.lightred,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_month,
                                color: AppColor.stockUnitColor,
                                size: 22,
                              ),
                               SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Payout Summary',
                                  style: GoogleFonts.poppins(
                                    color: AppColor.stockUnitColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.012),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            CustomAttendanceCard(
                              icon: Icons.currency_rupee,
                              backgroundColor: AppColor.lightgreen,
                              iconBackgroundColor: AppColor.iconbggreen,
                              iconColor: AppColor.green,
                              valueColor: AppColor.green,
                              textColor: AppColor.gey,
                              value: totalEarnedVal,
                              text: 'Total Earned',
                              width: Sizes.screenWidth * 0.29,
                              height: Sizes.screenHeight * 0.060,
                            ),
                            CustomAttendanceCard(
                              icon: Icons.currency_rupee,
                              backgroundColor: AppColor.blueverylight,
                              iconBackgroundColor: AppColor.bluelight,
                              iconColor: AppColor.blue,
                              valueColor: AppColor.blue,
                              textColor: AppColor.gey,
                              value: totalPaidVal,
                              text: 'Total Paid',
                              width: Sizes.screenWidth * 0.29,
                              height: Sizes.screenHeight * 0.060,
                            ),
                            CustomAttendanceCard(
                              icon: Icons.currency_rupee,
                              backgroundColor: AppColor.lightred,
                              iconBackgroundColor: AppColor.lightredbg,
                              iconColor: AppColor.stockUnitColor,
                              valueColor: AppColor.stockUnitColor,
                              textColor: AppColor.gey,
                              value: remainingVal,
                              text: 'Remaining',
                              width: Sizes.screenWidth * 0.29,
                              height: Sizes.screenHeight * 0.060,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: Sizes.screenWidth * 0.025,
                      vertical: Sizes.screenHeight * 0.01,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColor.grey,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: Sizes.screenWidth * 0.025,
                            vertical: Sizes.screenHeight * 0.012,
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.bgbacklight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.fact_check,
                                color: AppColor.stockUnitColor,
                                size: 22,
                              ),
                              SizedBox(width: Sizes.screenWidth * 0.02),
                               Text(
                                "Payout Details",
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColor.stockUnitColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.006),
                        Container(
                          padding: EdgeInsets.symmetric(
                            vertical: Sizes.screenHeight * 0.012,
                          ),
                          color:  AppColor.bgbacklight,
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Center(
                                  child: Text(
                                    "Date",
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.bold,
                                      color: AppColor.stockUnitColor,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Center(
                                  child: Text(
                                    "Amount",
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.bold,
                                      color: AppColor.stockUnitColor,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Center(
                                  child: Text(
                                    "Mode",
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.bold,
                                      color: AppColor.stockUnitColor,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Center(
                                  child: Text(
                                    "Notes",
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.bold,
                                      color: AppColor.stockUnitColor,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        filteredHistoryList.isEmpty
                            ? Padding(
                                padding:  EdgeInsets.all(20.0),
                                child: Text(
                                  'No payment history found',
                                  style: GoogleFonts.poppins(color: AppColor.gey),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics:  NeverScrollableScrollPhysics(),
                                itemCount: filteredHistoryList.length,
                                itemBuilder: (context, index) {
                                  final item = filteredHistoryList[index];
                                  final dateStr = DataFormatter.dateShort(item.paymentDate);
                                  final amount = item.amount?.toString() ?? '0';
                                  final mode = item.paymentMode?.toString() ?? '-';
                                  final notes = item.notes?.toString() ?? '-';

                                  return Container(
                                    padding: EdgeInsets.symmetric(
                                      vertical: Sizes.screenHeight * 0.008,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(
                                          color: AppColor.grey,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Center(
                                            child: Text(
                                              dateStr,
                                              style: GoogleFonts.poppins(
                                                fontSize: 13,
                                                color: AppColor.gey,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Center(
                                            child: Text(
                                              '₹ $amount',
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: AppColor.gey,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Center(
                                            child: Text(
                                              mode,
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: AppColor.gey,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 3,
                                          child: Center(
                                            child: Text(
                                              notes,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: AppColor.gey,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ],
                    ),
                  ),
                ],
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
        padding: EdgeInsets.symmetric(
          horizontal: Sizes.screenWidth * 0.010,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Labour Payout Details',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColor.stockUnitColor,
                  ),
                ),
                Text(
                  'Check Payment summary Details',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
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

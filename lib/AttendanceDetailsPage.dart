import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'Constant/Constant_Appbar.dart';
import 'Constant/Constant_Color.dart';
import 'Constant/Constant_attendence_card.dart';
import 'Constant/Constantrangecalender.dart';
import 'Constant/Sizes.dart';
import 'dailyattendence.dart';
import 'viewmodel/attendenceView_model.dart';

class AttendanceDetailsPage extends StatefulWidget {
  final dynamic labourData;
  final dynamic labourId;

  const AttendanceDetailsPage({
    super.key,
    this.labourData,
    this.labourId,
  });

  @override
  State<AttendanceDetailsPage> createState() =>
      _AttendanceDetailsPageState();
}

class _AttendanceDetailsPageState extends State<AttendanceDetailsPage> {
  DateTime? fromDate;
  DateTime? toDate;
  bool isRange = true;
  List<Map<String, dynamic>> _localAttendanceList = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    fromDate = DateTime(now.year, now.month, 1);
    toDate = now;
    isRange = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      applyDateFilter();
      _loadLocalAttendanceRecords();
    });
  }

  Future<void> _loadLocalAttendanceRecords() async {
    if (fromDate == null || toDate == null) return;
    List<Map<String, dynamic>> loadedList = [];
    final int targetLabourId = widget.labourId ?? widget.labourData?.id ?? 1;

    DateTime current = DateTime(fromDate!.year, fromDate!.month, fromDate!.day);
    DateTime endDate = DateTime(toDate!.year, toDate!.month, toDate!.day);

    while (!current.isAfter(endDate)) {
      String yyyy = current.year.toString();
      String mm = current.month.toString().padLeft(2, '0');
      String dd = current.day.toString().padLeft(2, '0');
      String dateStr = '$yyyy-$mm-$dd';

      Map<int, String> dayMap = await AttendanceStorage.getAttendance(dateStr);
      if (dayMap.containsKey(targetLabourId)) {
        String status = dayMap[targetLabourId]!;
        if (status.isNotEmpty) {
          loadedList.add({
            "date": dateStr,
            "status": status,
            "overtime": "0 Hrs",
          });
        }
      }

      current = current.add(const Duration(days: 1));
    }

    if (mounted) {
      setState(() {
        _localAttendanceList = loadedList;
      });
    }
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
        _loadLocalAttendanceRecords();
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

    String startDate =
        '${fromDate!.year}-${fromDate!.month.toString().padLeft(2, '0')}-${fromDate!.day.toString().padLeft(2, '0')}';

    String endDate = isRange && toDate != null
        ? '${toDate!.year}-${toDate!.month.toString().padLeft(2, '0')}-${toDate!.day.toString().padLeft(2, '0')}'
        : startDate;

    final vm = Provider.of<LabourDetailViewModel>(context, listen: false);
    final id = widget.labourId ?? widget.labourData?.id ?? 1;
    vm.labourDetailApi(id: id, fromDate: startDate, toDate: endDate);
    _loadLocalAttendanceRecords();
  }

  @override
  Widget build(BuildContext context) {
    final labourVM = Provider.of<LabourDetailViewModel>(context);
    final model = labourVM.labourDetailModel;
    final labour = model?.labour;
    final summary = model?.summary?.attendance;
    final history = model?.attendanceHistory ?? [];

    Map<String, Map<String, dynamic>> combinedMap = {};
    for (var e in history) {
      if (e.attendanceDate != null) {
        String rawDate = e.attendanceDate!.trim();
        String normDate = rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
        combinedMap[normDate] = {
          "date": normDate,
          "status": e.status ?? 'Present',
          "bricksCount": e.bricksCount,
          "overtime": (e.overtimeHours != null && e.overtimeHours! > 0) ? '${e.overtimeHours} Hrs' : '00',
        };
      }
    }

    for (var loc in _localAttendanceList) {
      String rawDate = loc["date"].toString().trim();
      String normDate = rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      String st = loc["status"]?.toString() ?? '';
      if (double.tryParse(st) != null) {
        combinedMap[normDate] = {
          "date": normDate,
          "status": "Present",
          "bricksCount": st,
          "overtime": "00",
        };
      } else {
        combinedMap[normDate] = loc;
      }
    }

    final attendanceList = combinedMap.values.toList();
    attendanceList.sort((a, b) => b["date"].compareTo(a["date"]));

    final String name = widget.labourData?.name ?? labour?.name ?? 'Rajesh Kumar';
    final String code = widget.labourData?.labourCode ?? labour?.labourCode ?? 'LAB-001';

    int calculatedPresent = 0;
    int calculatedHalf = 0;
    int calculatedAbsent = 0;
    int calculatedOvertime = 0;

    for (var item in attendanceList) {
      String st = (item["status"] ?? '').toString().toLowerCase();
      if (st == 'present') {
        calculatedPresent++;
      } else if (st == 'half day' || st == 'half' || st == 'halfday') {
        calculatedHalf++;
      } else if (st == 'absent') {
        calculatedAbsent++;
      }
      String ot = (item["overtime"] ?? '0').toString();
      int otNum = int.tryParse(ot.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      calculatedOvertime += otNum;
    }

    final String presentVal = calculatedPresent.toString();
    final String halfVal = calculatedHalf.toString();
    final String absentVal = calculatedAbsent.toString();
    final String overtimeVal = (summary?.totalOvertimeHours != null && summary!.totalOvertimeHours! > 0)
        ? summary.totalOvertimeHours.toString()
        : calculatedOvertime.toString();

    return Scaffold(
      backgroundColor: AppColor.bodybackgroundColor,
      appBar: ConstantAppBar(
        title: 'Dashboard',
        showBranding: true,
        showBackButton: true,
        logoAsset: 'assets/logo.jpg',
      ),
      body: labourVM.loading
          ? Center(child: CircularProgressIndicator())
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
                    padding: EdgeInsets.all(8),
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
                                  'Attendance Summary',
                                  style: GoogleFonts.poppins(
                                    color: AppColor.stockAmountColor,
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
                              icon: Icons.check_circle,
                              backgroundColor: AppColor.lightgreen,
                              iconBackgroundColor: AppColor.iconbggreen,
                              iconColor: AppColor.green,
                              valueColor: AppColor.green,
                              textColor: AppColor.gey,
                              value: presentVal,
                              text: 'Present',
                              width: Sizes.screenWidth * 0.215,
                              height: Sizes.screenHeight * 0.055,
                            ),
                            CustomAttendanceCard(
                              icon: Icons.timelapse,
                              backgroundColor: AppColor.lightyellow,
                              iconBackgroundColor: AppColor.lightmediumyellow,
                              iconColor: AppColor.darkyellow,
                              valueColor: AppColor.stockAmountColor,
                              textColor: AppColor.gey,
                              value: halfVal,
                              text: 'Half Day',
                              width: Sizes.screenWidth * 0.215,
                              height: Sizes.screenHeight * 0.055,
                            ),
                            CustomAttendanceCard(
                              icon: Icons.close,
                              backgroundColor: AppColor.lightred,
                              iconBackgroundColor: AppColor.lightredbg,
                              iconColor: AppColor.stockUnitColor,
                              valueColor: AppColor.stockUnitColor,
                              textColor: AppColor.gey,
                              value: absentVal,
                              text: 'Absent',
                              width: Sizes.screenWidth * 0.210,
                              height: Sizes.screenHeight * 0.055,
                            ),
                            CustomAttendanceCard(
                              icon: Icons.remove_circle,
                              backgroundColor: AppColor.verylightredbg,
                              iconBackgroundColor: AppColor.lightredbg,
                              iconColor: AppColor.stockUnitColor,
                              valueColor: AppColor.stockUnitColor,
                              textColor: AppColor.gey,
                              value: overtimeVal,
                              text: 'Overtime',
                              width: Sizes.screenWidth * 0.215,
                              height: Sizes.screenHeight * 0.055,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Attendance Details List
                  Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: Sizes.screenWidth * 0.025,
                      vertical: Sizes.screenHeight * 0.01,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.grey.shade200,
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
                            color: Color(0xFFFFE5E5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.fact_check,
                                color: Color(0xFFB3261E),
                                size: 22,
                              ),
                              SizedBox(width: 8),
                              Text(
                                "Attendance Details",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFB3261E),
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
                          color: Color(0xFFFFE5E5),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: Center(
                                  child: Text(
                                    "Date",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFB3261E),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 4,
                                child: Center(
                                  child: Text(
                                    "Status",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFB3261E),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Center(
                                  child: Text(
                                    "Overtime",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFB3261E),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        attendanceList.isEmpty
                            ? Padding(
                                padding:  EdgeInsets.all(20.0),
                                child: Text(
                                  'No attendance history found',
                                  style: GoogleFonts.poppins(color: AppColor.gey),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: NeverScrollableScrollPhysics(),
                                itemCount: attendanceList.length,
                                itemBuilder: (context, index) {
                                  final item = attendanceList[index];
                                  final status = item["status"] ?? 'Present';
                                  final bricksCount = item["bricksCount"];
                                  final date = item["date"] ?? '';
                                  final overtime = item["overtime"]?.toString() ?? '0';

                                  String displayStatus = status;
                                  if (bricksCount != null && bricksCount.toString().isNotEmpty && bricksCount.toString() != '0') {
                                    displayStatus = "$bricksCount bricks";
                                  } else if (double.tryParse(status) != null) {
                                    displayStatus = "$status bricks";
                                  }

                                  final double overtimeValue =
                                      double.tryParse(overtime.replaceAll(' Hrs', '').trim()) ?? 0;

                                  final bool hasOvertime = overtimeValue > 0;

                                  final String overtimeText =
                                  hasOvertime ? '$overtimeValue Hrs' : '00';

                                  Color statusColor;
                                  Color statusBg;
                                  IconData statusIcon;

                                  if (status.toLowerCase() == 'present') {
                                    statusColor = Colors.green;
                                    statusBg = Color(0xFFE3F8E8);
                                    statusIcon = Icons.check_circle;
                                  } else if (status.toLowerCase() == 'half day' || status.toLowerCase() == 'halfday') {
                                    statusColor = Colors.orange;
                                    statusBg = Color(0xFFFFF0DF);
                                    statusIcon = Icons.access_time;
                                  } else if (status.toLowerCase() == 'absent') {
                                    statusColor = Colors.red;
                                    statusBg = Color(0xFFFFE5E5);
                                    statusIcon = Icons.cancel;
                                  } else {
                                    statusColor = Colors.grey;
                                    statusBg = Color(0xFFF1F2F8);
                                    statusIcon = Icons.help_outline;
                                  }

                                  return Container(
                                    padding: EdgeInsets.symmetric(
                                      vertical: Sizes.screenHeight * 0.006,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(
                                          color: Colors.grey.shade100,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 4,
                                          child: Center(
                                            child: Text(
                                              date,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Color(0xFF26345B),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 4,
                                          child: Center(
                                            child: Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: statusBg,
                                                borderRadius: BorderRadius.circular(25),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    statusIcon,
                                                    color: statusColor,
                                                    size: 17,
                                                  ),
                                                  SizedBox(width: 5),
                                                  Text(
                                                    displayStatus,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: statusColor,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 3,
                                          child: Center(
                                            child: Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: hasOvertime ? Color(0xFFF1DFFF) : Color(0xFFF1F2F8),
                                                borderRadius: BorderRadius.circular(25),
                                              ),
                                              child: Text(
                                                overtime,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                  color: hasOvertime ? Color(0xFF8125B5) : Color(0xFF26345B),
                                                ),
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
                  'Labour Attendance Details',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColor.stockUnitColor,
                  ),
                ),
                Text(
                  'Check Attendance summary and overtime Details',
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

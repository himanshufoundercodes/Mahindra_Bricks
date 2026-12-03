import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mahindra_bricks/Constant/Constant_Color.dart';
import 'package:mahindra_bricks/utils/utils.dart';
import 'package:mahindra_bricks/viewmodel/dailyattendenceview_model.dart';
import 'package:mahindra_bricks/viewmodel/save_attendance_viewmodel.dart';
import 'package:provider/provider.dart';
import 'Constant/Constant_Appbar.dart';
import 'Constant/Constantcustomecalender.dart';
import 'Constant/Constnat_Appbutton.dart';
import 'Constant/Sizes.dart';
import 'circularprogressindicator.dart';
import 'dailyattendencesummary.dart';
import 'model/dailyattendence.dart';

class Dailyattendence extends StatefulWidget {
  const Dailyattendence({super.key});

  @override
  State<Dailyattendence> createState() => _DailyattendenceState();
}

class _DailyattendenceState extends State<Dailyattendence> {
  DateTime? selectedPaymentDate = DateTime.now();
  DateTime selectedDate = DateTime.now();
  final TextEditingController searchController = TextEditingController();
  final Map<int, String> _attendanceStatus = {};
  final Map<int, TextEditingController> _overtimeControllers = {};
  final Map<int, TextEditingController> _bricksControllers = {};
  Map<int, bool> labourToggleStatus = {};
  Map<int, String> labourBrickRate = {};
  String selectedStatusFilter = 'All';

  bool _isLabourContract(Workers labour) {
    int labourId = labour.labourId;
    String sId = labourId.toString();
    String code = labour.labourCode.trim().toLowerCase();
    String name = labour.name.trim().toLowerCase();

    for (var entry in labourToggleStatus.entries) {
      String k = entry.key.toString();
      if ((k == sId || (code.isNotEmpty && k == code) || (name.isNotEmpty && k == name)) && entry.value == true) {
        return true;
      }
      if ((k == sId || (code.isNotEmpty && k == code) || (name.isNotEmpty && k == name)) && entry.value == false) {
        return false;
      }
    }

    return labour.wageType?.toString().toLowerCase() == 'contract';
  }

  @override
  void initState() {
    super.initState();
    _loadLabourToggles();
    searchController.addListener(() {
      setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchAttendanceForDate(selectedDate);
    });
  }

  Future<void> _loadLabourToggles() async {
    final statusMap = await LabourToggleStorage.getStatusMap();
    final rateMap = await LabourToggleStorage.getRateMap();
    if (mounted) {
      setState(() {
        labourToggleStatus = statusMap;
        labourBrickRate = rateMap;
      });
    }
  }

  Future<void> _fetchAttendanceForDate(DateTime date) async {
    final formattedDate = DateFormat('yyyy-MM-dd').format(date);
    _attendanceStatus.clear();

    final localAttendance = await AttendanceStorage.getAttendance(formattedDate);
    if (localAttendance.isNotEmpty && mounted) {
      setState(() {
        _attendanceStatus.addAll(localAttendance);
      });
    }

    if (!mounted) return;
    await Provider.of<DailyattendenceViewModel>(
      context,
      listen: false,
    ).AttendenceApi(date: formattedDate);

    if (!mounted) return;
    final refreshedAttendance = await AttendanceStorage.getAttendance(formattedDate);
    if (refreshedAttendance.isNotEmpty && mounted) {
      setState(() {
        _attendanceStatus.addAll(refreshedAttendance);
      });
    }
  }

  @override
  void dispose() {
    searchController.dispose();

    for (var controller in _overtimeControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  bool _canMarkAttendance() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDate = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);

    if (targetDate.isAfter(today)) {
      return false;
    }
    if (targetDate.isAtSameMomentAs(today)) {
      return now.hour >= 9;
    }
    return true;
  }

  String _getLabourStatus(Workers labour) {
    final statusFromMap = _attendanceStatus[labour.labourId];
    if (statusFromMap != null && statusFromMap.isNotEmpty) {
      return statusFromMap;
    }
    if (labour.status != null) {
      final s = labour.status.toString().trim();
      if (s.isNotEmpty && s.toLowerCase() != 'null') {
        if (s.toLowerCase() == 'present') return 'Present';
        if (s.toLowerCase() == 'absent') return 'Absent';
        if (s.toLowerCase() == 'half day' || s.toLowerCase() == 'half') return 'Half Day';
        return s;
      }
    }
    return '';
  }

  bool _isAllAttendanceMarked(List<Workers> workers) {
    if (workers.isEmpty) return false;
    for (var labour in workers) {
      final labourId = labour.labourId;
      final isContract = _isLabourContract(labour);
      if (isContract) {
        final val = _bricksControllers[labourId]?.text.trim() ?? _attendanceStatus[labourId] ?? '';
        if (val.isEmpty || (double.tryParse(val) ?? 0) <= 0) {
          return false;
        }
      } else {
        if (_getLabourStatus(labour).isEmpty) {
          return false;
        }
      }
    }
    return true;
  }

  List<Workers> attendenceWorkersList() {
    return Provider.of<DailyattendenceViewModel>(
      context,
      listen: false,
    ).dailyattendenceModel?.workers ?? [];
  }

  Future<void> saveAttendance() async {
    if (!_canMarkAttendance()) {
      Utils.showErrorMessage(context, 'Attendance can only be marked after 6:00 PM');
      return;
    }

    final allWorkers = attendenceWorkersList();

    if (!_isAllAttendanceMarked(allWorkers)) {
      Utils.showErrorMessage(context, 'Please select attendance for all labours');
      return;
    }

    List<Map<String, dynamic>> attendanceList = [];

    for (var labour in allWorkers) {
      final labourId = labour.labourId;
      final isContract = _isLabourContract(labour);

      if (isContract) {
        final amountText = _bricksControllers[labourId]?.text.trim() ?? _attendanceStatus[labourId] ?? '0';
        num amount = num.tryParse(amountText) ?? 0;
        if (amount > 0 || amountText.isNotEmpty) {
          attendanceList.add({
            "labour_id": labourId,
            "amount": amount,
            "bricks_count": amount,
            "status": "Present",
          });
        }
      } else {
        final status = _getLabourStatus(labour);
        if (status.isEmpty) continue;

        final overtimeHours =
            _overtimeControllers[labourId]?.text ?? '0';

        attendanceList.add({
          "labour_id": labourId,
          "status": status.toLowerCase() == 'present'
              ? 'present'
              : status.toLowerCase() == 'absent'
              ? 'absent'
              : 'Half Day',
          "overtime_hours": int.tryParse(overtimeHours) ?? 0,
          "rate_per_hour": labour.dailyRate,
        });
      }
    }

    if (attendanceList.isEmpty) {
      Utils.showErrorMessage(context, 'Please mark attendance first');
      return;
    }

    final date = DateFormat('yyyy-MM-dd').format(selectedDate);

    bool success = await Provider.of<SaveAttendanceViewmodel>(
      context,
      listen: false,
    ).saveDailyAttendanceApi(
      date,
      attendanceList,
    );

    if (!mounted) return;

    if (success) {
      Utils.showSuccessMessage(context, 'Attendance saved successfully');
      final formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate);
      await AttendanceStorage.saveAttendance(formattedDate, _attendanceStatus);
      await _fetchAttendanceForDate(selectedDate);
    } else {
      final errorMsg = Provider.of<SaveAttendanceViewmodel>(
        context,
        listen: false,
      ).errorMessage ?? 'Something went wrong';

      Utils.showErrorMessage(context, errorMsg);
    }
  }

  List<Workers> getFilteredWorkers(List<Workers>? apiWorkers) {
    if (apiWorkers == null) return [];
    String query = searchController.text.toLowerCase();
    return apiWorkers.where((worker) {
      final name = worker.name.toLowerCase();
      final mobile = worker.mobile.toLowerCase();
      final matchesSearch = query.isEmpty || name.contains(query) || mobile.contains(query);

      final status = _getLabourStatus(worker);
      bool matchesFilter = true;
      if (selectedStatusFilter == 'Present') {
        matchesFilter = status == 'Present';
      } else if (selectedStatusFilter == 'Half Day') {
        matchesFilter = status == 'Half Day';
      } else if (selectedStatusFilter == 'Absent') {
        matchesFilter = status == 'Absent';
      } else if (selectedStatusFilter == 'Not Marked') {
        matchesFilter = status.isEmpty;
      }

      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final attendenceList = Provider.of<DailyattendenceViewModel>(context);
    final apiModel = attendenceList.dailyattendenceModel;
    if (apiModel?.date != null && apiModel!.date.isNotEmpty) {
      final parsedApiDate = DateTime.tryParse(apiModel.date);
      if (parsedApiDate != null &&
          (parsedApiDate.year != selectedDate.year ||
              parsedApiDate.month != selectedDate.month ||
              parsedApiDate.day != selectedDate.day) &&
          !attendenceList.loading) {
        // Sync selectedDate with API response date if needed
      }
    }

    final allWorkersList = apiModel?.workers ?? [];
    final workers = getFilteredWorkers(apiModel?.workers);

    int liveTotalLabour = allWorkersList.length;
    int livePresentCount = 0;
    int liveHalfDayCount = 0;
    int liveAbsentCount = 0;
    int liveNotMarkedCount = 0;

    for (var labour in allWorkersList) {
      final status = _getLabourStatus(labour);
      if (status == 'Present') {
        livePresentCount++;
      } else if (status == 'Half Day') {
        liveHalfDayCount++;
      } else if (status == 'Absent') {
        liveAbsentCount++;
      } else {
        liveNotMarkedCount++;
      }
    }

    final canSave = _canMarkAttendance() && _isAllAttendanceMarked(allWorkersList);

    return Scaffold(
      backgroundColor: AppColor.bodybackgroundColor,
      appBar:  ConstantAppBar(
        title: 'Dashboard',
        showBranding: true,
        showBackButton: true,
        logoAsset: 'assets/logo.jpg',
      ),
      body: RefreshIndicator(
        color: AppColor.stockAmountColor,
        backgroundColor: Colors.white,
        displacement: 50,
        onRefresh: () async {
          final formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate);
          await Provider.of<DailyattendenceViewModel>(
            context,
            listen: false,
          ).AttendenceApi(date: formattedDate);
        },
        child: SingleChildScrollView(
          physics:  AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              _buildHeader(),
              SizedBox(height: Sizes.screenHeight * 0.016),

              Container(
                height: Sizes.screenHeight * 0.062,
                margin: EdgeInsets.symmetric(
                  horizontal: Sizes.screenWidth * 0.025,
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: Sizes.screenWidth * 0.015,
                ),
                decoration: BoxDecoration(
                  color:  Color(0xFFFFF9F6),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color:  Color(0xFFF0E8E3),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      height: Sizes.screenHeight * 0.040,
                      width: Sizes.screenWidth * 0.082,
                      decoration: BoxDecoration(
                        color:  Color(0xFFFFE9E2),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child:  Icon(
                        Icons.calendar_month,
                        color: Color(0xFF9E2424),
                        size: 22,
                      ),
                    ),

                    SizedBox(width: Sizes.screenWidth * 0.02),

                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        setState(() {
                          selectedDate =
                              selectedDate.subtract(const Duration(days: 1));
                        });
                        _fetchAttendanceForDate(selectedDate);
                      },
                      child:  Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: Icon(
                          Icons.chevron_left,
                          color: Color(0xFF9E2424),
                          size: 22,
                        ),
                      ),
                    ),

                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            DateFormat('dd MMM yyyy').format(selectedDate),
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color:  Color(0xFF273142),
                            ),
                          ),
                          Text(
                            DateFormat('EEEE').format(selectedDate),
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              color:  Color(0xFF777777),
                            ),
                          ),
                        ],
                      ),
                    ),

                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        final now = DateTime.now();
                        final today = DateTime(now.year, now.month, now.day);
                        final nextDate = selectedDate.add( Duration(days: 1));
                        final nextDateOnly =
                            DateTime(nextDate.year, nextDate.month, nextDate.day);

                        if (nextDateOnly.isAfter(today)) {
                          Utils.showErrorMessage(context, "Cannot select future date");
                          return;
                        }

                        setState(() {
                          selectedDate = nextDate;
                        });
                        _fetchAttendanceForDate(selectedDate);
                      },
                      child:  Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: Icon(
                          Icons.chevron_right,
                          color: Color(0xFF9E2424),
                          size: 22,
                        ),
                      ),
                    ),

                    SizedBox(width: Sizes.screenWidth * 0.015),

                    InkWell(
                      borderRadius: BorderRadius.circular(7),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (dialogContext) {
                            return Dialog(
                              backgroundColor: Colors.transparent,
                              insetPadding: EdgeInsets.symmetric(
                                horizontal: Sizes.screenWidth * 0.05,
                              ),
                              child: CustomCalendar(
                                isRange: false,
                                selectedDate: selectedDate,
                                maxDate: DateTime.now(),
                                onDateSelected: (date) {
                                  final now = DateTime.now();
                                  final today = DateTime(now.year, now.month, now.day);
                                  final target =
                                      DateTime(date.year, date.month, date.day);

                                  if (target.isAfter(today)) {
                                    Utils.showErrorMessage(
                                        context, "Cannot select future date");
                                    return;
                                  }

                                  setState(() {
                                    selectedDate = date;
                                  });
                                  Navigator.pop(dialogContext);
                                  _fetchAttendanceForDate(selectedDate);
                                },
                              ),
                            );
                          },
                        );
                      },
                      child: Container(
                        height: Sizes.screenHeight * 0.040,
                        padding: EdgeInsets.symmetric(
                          horizontal: Sizes.screenWidth * 0.02,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.bgbacklight,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: AppColor.bgbacklight,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_month,
                              size: 14,
                              color: AppColor.stockUnitColor,
                            ),
                            SizedBox(width: Sizes.screenWidth * 0.01),
                            Text(
                              'Select Date',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: AppColor.stockUnitColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: Sizes.screenHeight * 0.016),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: Sizes.screenWidth * 0.025,
                ),
                child: Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          SizedBox(
                            width: Sizes.screenWidth * 0.25,
                            child: _attendanceCard(
                              icon: Icons.groups,
                              count: liveTotalLabour.toString(),
                              title: 'Total Labour',
                              iconColor: AppColor.stockUnitColor,
                              bgColor: AppColor.bgbacklight,
                              isSelected: selectedStatusFilter == 'All',
                              onTap: () {
                                setState(() {
                                  selectedStatusFilter = 'All';
                                });
                              },
                            ),
                          ),
                          SizedBox(width: Sizes.screenWidth * 0.015),
                          SizedBox(
                            width: Sizes.screenWidth * 0.25,
                            child: _attendanceCard(
                              icon: Icons.check_circle,
                              count: livePresentCount.toString(),
                              title: 'Present',
                              iconColor: AppColor.green,
                              bgColor: AppColor.lightgreenbg,
                              isSelected: selectedStatusFilter == 'Present',
                              onTap: () {
                                setState(() {
                                  selectedStatusFilter = 'Present';
                                });
                              },
                            ),
                          ),
                          SizedBox(width: Sizes.screenWidth * 0.015),
                          SizedBox(
                            width: Sizes.screenWidth * 0.25,
                            child: _attendanceCard(
                              icon: Icons.watch_later,
                              count: liveHalfDayCount.toString(),
                              title: 'Half Day',
                              iconColor: AppColor.yellow,
                              bgColor: AppColor.lightyellow,
                              isSelected: selectedStatusFilter == 'Half Day',
                              onTap: () {
                                setState(() {
                                  selectedStatusFilter = 'Half Day';
                                });
                              },
                            ),
                          ),
                          SizedBox(width: Sizes.screenWidth * 0.015),
                          SizedBox(
                            width: Sizes.screenWidth * 0.25,
                            child: _attendanceCard(
                              icon: Icons.cancel,
                              count: liveAbsentCount.toString(),
                              title: 'Absent',
                              iconColor: AppColor.red2,
                              bgColor: AppColor.verylightredbg,
                              isSelected: selectedStatusFilter == 'Absent',
                              onTap: () {
                                setState(() {
                                  selectedStatusFilter = 'Absent';
                                });
                              },
                            ),
                          ),
                          SizedBox(width: Sizes.screenWidth * 0.015),
                          SizedBox(
                            width: Sizes.screenWidth * 0.25,
                            child: _attendanceCard(
                              icon: Icons.remove_circle,
                              count: liveNotMarkedCount.toString(),
                              title: 'Not Marked',
                              iconColor: AppColor.bggrey,
                              bgColor: AppColor.darkgrey,
                              isSelected: selectedStatusFilter == 'Not Marked',
                              onTap: () {
                                setState(() {
                                  selectedStatusFilter = 'Not Marked';
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: Sizes.screenHeight * 0.012),

                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: Sizes.screenWidth * 0.02,
                        vertical: Sizes.screenHeight * 0.0075,
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.lightyellow,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColor.borderyellow),
                      ),
                      child: Row(
                        children: [
                          Container(
                            height: Sizes.screenHeight * 0.034,
                            width: Sizes.screenWidth * 0.07,
                            decoration: BoxDecoration(
                              color: AppColor.bgbacklight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.access_time,
                              color: AppColor.stockUnitColor,
                              size: 18,
                            ),
                          ),
                          SizedBox(width: Sizes.screenWidth * 0.02),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Attendance can be marked after 6:00 PM',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: AppColor.stockUnitColor,
                                  ),
                                ),
                                SizedBox(height: Sizes.screenHeight * 0.0014),
                                Text(
                                  'You can mark or update attendance for this date',
                                  style: GoogleFonts.poppins(
                                    fontSize: 7.5,
                                    color: AppColor.gey,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(width: Sizes.screenWidth * 0.0125),

                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: Sizes.screenWidth * 0.02,
                              vertical: Sizes.screenHeight * 0.006,
                            ),
                            decoration: BoxDecoration(
                              color: AppColor.bgmedium,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.access_time_filled,
                                  size: 16,
                                  color: AppColor.red2,
                                ),
                                SizedBox(width: Sizes.screenWidth * 0.0125),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Current Time',
                                      style: GoogleFonts.poppins(
                                        fontSize: 8,
                                        color: AppColor.black87,
                                      ),
                                    ),
                                    Text(
                                      DateFormat('hh:mm a').format(DateTime.now()),
                                      style: GoogleFonts.poppins(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: AppColor.stockUnitColor,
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
                  ],
                ),
              ),
              SizedBox(height: Sizes.screenHeight * 0.012),
              Column(
                children: [
                  if (attendenceList.loading)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: Sizes.screenHeight * 0.05,
                        ),
                        child: Circularprogressindicator(),
                      ),
                    )

                  else if (attendenceList.errorMessage != null)
                    Center(
                      child: Column(
                        children: [
                          Text(attendenceList.errorMessage!),
                          SizedBox(height: Sizes.screenHeight * 0.012),
                          CustomButton(
                            text: 'Retry',
                            onPressed: () => _fetchAttendanceForDate(selectedDate),
                          ),
                        ],
                      ),
                    )
                  else if (workers.isEmpty)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: Sizes.screenHeight * 0.025,
                        ),
                        child: Text(
                          'No labour attendance records found.',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color:  Color(0xFF777777),
                          ),
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      itemCount: workers.length,
                      shrinkWrap: true,
                      physics:  NeverScrollableScrollPhysics(),
                      itemBuilder: (context, index) {
                        final labour = workers[index];
                        final labourId = labour.labourId;
                        final currentStatus = _getLabourStatus(labour);
                        final isContract = (labour.wageType?.toString().toLowerCase() == 'contract') || (labourToggleStatus[labourId] ?? false);

                        return InkWell(
                          onTap: () {
                            // Navigator.push(
                            //   context,
                            //   MaterialPageRoute(
                            //     builder: (context) => DailyAttendanceSummary(
                            //       labour: labour,
                            //       selectedDate: selectedDate,
                            //       attendanceStatus: currentStatus,
                            //     ),
                            //   ),
                            // );
                          },
                          borderRadius: BorderRadius.circular(9),
                          child: Container(
                            margin:  EdgeInsets.only(bottom: 8, left: 10, right: 10),
                            padding:  EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColor.white,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                  color: AppColor.grey),
                            ),
                            child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          labour.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: AppColor.black,
                                          ),
                                        ),
                                        SizedBox(height: Sizes.screenHeight * 0.002),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.call,
                                              size: 10,
                                              color: AppColor.gey,
                                            ),
                                            SizedBox(width: Sizes.screenWidth * 0.008),
                                            Expanded(
                                              child: Text(
                                                labour.mobile,
                                                maxLines: 1,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 8.5,
                                                  color: AppColor.gey,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    height: Sizes.screenHeight * 0.0325,
                                    width: Sizes.screenWidth * 0.0025,
                                    color: AppColor.grey,
                                  ),
                                  SizedBox(width: Sizes.screenWidth * 0.008),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isContract ? 'Contract' : 'Daily Rate',
                                        style: GoogleFonts.poppins(
                                          fontSize: 8,
                                          color: AppColor.gey,
                                        ),
                                      ),
                                      Text(
                                        isContract
                                            ? (labourBrickRate[labourId] != null && labourBrickRate[labourId]!.isNotEmpty
                                                ? '₹ ${labourBrickRate[labourId]}'
                                                : (labour.perBrickRate != null && labour.perBrickRate.toString().isNotEmpty && labour.perBrickRate.toString() != '0'
                                                    ? '₹ ${labour.perBrickRate}'
                                                    : (labour.dailyRate != null && labour.dailyRate.toString().isNotEmpty && labour.dailyRate.toString() != '0'
                                                        ? '₹ ${labour.dailyRate}'
                                                        : 'Contract')))
                                            : '₹ ${labour.dailyRate ?? 0}',
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColor.stockUnitColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(width: Sizes.screenWidth * 0.015),
                                  isContract
                                      ? SizedBox(
                                          width: Sizes.screenWidth * 0.55,
                                          height: Sizes.screenHeight * 0.045,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: Colors.grey.shade300),
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: TextField(
                                                    controller: _bricksControllers.putIfAbsent(
                                                      labourId,
                                                      () => TextEditingController(
                                                        text: _attendanceStatus[labourId] ?? '',
                                                      ),
                                                    ),
                                                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.w500,
                                                      color: AppColor.black,
                                                    ),
                                                    decoration: InputDecoration(
                                                      hintText: 'Today Production',
                                                      hintStyle: GoogleFonts.poppins(
                                                        fontSize: 11,
                                                        color: AppColor.gey,
                                                      ),
                                                      border: InputBorder.none,
                                                      isDense: true,
                                                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                                    ),
                                                    onChanged: (val) {
                                                      _attendanceStatus[labourId] = val;
                                                      setState(() {});
                                                    },
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _attendanceOption(
                                              'Present',
                                              AppColor.lightgreen,
                                              AppColor.green,
                                              isSelected: currentStatus == 'Present',
                                              onTap: () async {
                                                setState(() {
                                                  if (currentStatus == 'Present') {
                                                    _attendanceStatus[labourId] = '';
                                                  } else {
                                                    _attendanceStatus[labourId] = 'Present';
                                                  }
                                                });
                                                final formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate);
                                                await AttendanceStorage.saveAttendance(formattedDate, _attendanceStatus);
                                              },
                                            ),
                                            SizedBox(width: Sizes.screenWidth * 0.01),
                                            _attendanceOption(
                                              'Half',
                                              AppColor.bghalf,
                                              AppColor.texthalf,
                                              isSelected: currentStatus == 'Half Day',
                                              onTap: () async {
                                                setState(() {
                                                  if (currentStatus == 'Half Day') {
                                                    _attendanceStatus[labourId] = '';
                                                  } else {
                                                    _attendanceStatus[labourId] = 'Half Day';
                                                  }
                                                });
                                                final formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate);
                                                await AttendanceStorage.saveAttendance(formattedDate, _attendanceStatus);
                                              },
                                            ),
                                            SizedBox(width: Sizes.screenWidth * 0.01),
                                            _attendanceOption(
                                              'Absent',
                                              AppColor.bgbacklight,
                                              AppColor.red,
                                              isSelected: currentStatus == 'Absent',
                                              onTap: () async {
                                                setState(() {
                                                  if (currentStatus == 'Absent') {
                                                    _attendanceStatus[labourId] = '';
                                                  } else {
                                                    _attendanceStatus[labourId] = 'Absent';
                                                  }
                                                });
                                                final formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate);
                                                await AttendanceStorage.saveAttendance(formattedDate, _attendanceStatus);
                                              },
                                            ),
                                          ],
                                        ),
                                ],
                              ),

                              if (!isContract) ...[
                                SizedBox(height: Sizes.screenHeight * 0.0075),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Overtime',
                                      style: GoogleFonts.poppins(
                                        fontSize: 9,
                                        color:  Color(0xFF687386),
                                      ),
                                    ),
                                    SizedBox(width: Sizes.screenWidth * 0.015),
                                    SizedBox(
                                      width: Sizes.screenWidth * 0.14,
                                      height: Sizes.screenHeight * 0.027,
                                      child: TextField(
                                        controller: _overtimeControllers.putIfAbsent(
                                          labourId,
                                          () => TextEditingController(
                                            text: labour.overtimeHours?.toString() ?? '0',
                                          ),
                                        ),
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          LengthLimitingTextInputFormatter(4),
                                        ],
                                        decoration: InputDecoration(
                                          hintText: labour.overtimeHours?.toString() ?? '0',
                                          hintStyle: GoogleFonts.poppins(fontSize: 10),
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: Sizes.screenWidth * 0.015,
                                            vertical: 0,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(4),
                                            borderSide:  BorderSide(
                                              color: Color(0xFFDADADA),
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(4),
                                            borderSide:  BorderSide(
                                              color: Color(0xFFDADADA),
                                            ),
                                          ),
                                        ),
                                        style: GoogleFonts.poppins(fontSize: 10),
                                      ),
                                    ),
                                    SizedBox(width: Sizes.screenWidth * 0.01),
                                    Text(
                                      'hrs',
                                      style: GoogleFonts.poppins(
                                        fontSize: 9,
                                        color:  Color(0xFF687386),
                                      ),
                                    ),
                                    SizedBox(width: Sizes.screenWidth * 0.02),
                                    SizedBox(
                                      width: Sizes.screenWidth * 0.14,
                                      height: Sizes.screenHeight * 0.027,
                                      child: TextField(
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          LengthLimitingTextInputFormatter(4),
                                        ],
                                        decoration: InputDecoration(
                                          hintText: labour.overtimeRate?.toString() ?? '0',
                                          hintStyle: GoogleFonts.poppins(fontSize: 10),
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: Sizes.screenWidth * 0.015,
                                            vertical: 0,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(4),
                                            borderSide:  BorderSide(
                                              color: Color(0xFFDADADA),
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(4),
                                            borderSide:  BorderSide(
                                              color: Color(0xFFDADADA),
                                            ),
                                          ),
                                        ),
                                        style: GoogleFonts.poppins(fontSize: 10),
                                      ),
                                    ),
                                    SizedBox(width: Sizes.screenWidth * 0.01),
                                    Text(
                                      '₹ / hr',
                                      style: GoogleFonts.poppins(
                                        fontSize: 9,
                                        color:  Color(0xFF687386),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        );
                      },
                    ),
                ],
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: Sizes.screenWidth * 0.025,
                  vertical: Sizes.screenHeight * 0.015,
                ),
                child: CustomButton(
                  padding: EdgeInsets.symmetric(
                    horizontal: Sizes.screenWidth * 0.025,
                  ),
                  height: Sizes.screenHeight * 0.055,
                  width: Sizes.screenWidth * 0.95,
                  type: CustomButtonType.filled,
                  text: 'Save Attendance',
                  textColor: AppColor.white,
                  borderColor: AppColor.stockTitleColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  onPressed: canSave
                      ? () {
                          saveAttendance();
                        }
                      : null,
                  iconOnLeft: true,
                  icon: Icons.save,
                  iconSize: 18,
                  iconSpacing: 2,
                ),
              ),
              SizedBox(height: Sizes.screenHeight * 0.0125),
            ],
          ),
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
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Sizes.screenWidth * 0.03,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ' Daily Attendance',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColor.stockAmountColor,
                    ),
                  ),
                  Text(
                    'Mark labour attendence for the selected date',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColor.gey,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: Sizes.screenWidth * 0.02),
          ],
        ),
      ),
    );
  }

  Widget _attendanceCard({
    required IconData icon,
    required String count,
    required String title,
    required Color iconColor,
    required Color bgColor,
    bool isSelected = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: Sizes.screenWidth * 0.01,
          vertical: Sizes.screenHeight * 0.011,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: isSelected ? iconColor : Colors.transparent,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 21, color: iconColor),
          SizedBox(width: Sizes.screenWidth * 0.0125),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  count,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: iconColor,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 8,
                    color:  Color(0xFF555555),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      )
    );
  }
}

Widget _attendanceOption(
    String title,
    Color bgColor,
    Color textColor, {
      required bool isSelected,
      required VoidCallback onTap,
    }) {
  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      padding:  EdgeInsets.symmetric(
        horizontal: Sizes.screenWidth * 0.0225,
        vertical: Sizes.screenHeight * 0.0085,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isSelected ? textColor : Colors.transparent,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSelected
                ? Icons.check_circle
                : Icons.radio_button_unchecked,
            size: 13,
            color: textColor,
          ),
          SizedBox(width: Sizes.screenWidth * 0.01),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 9,
              fontWeight: isSelected
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: textColor,
            ),
          ),
        ],
      ),
    ),
  );
}

class AttendanceStorage {
  static const String _prefix = 'attendance_status_';

  static String _getKey(String dateStr) => '$_prefix$dateStr';

  static Future<void> saveAttendance(String dateStr, Map<int, String> attendanceMap) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final Map<String, String> stringMap = attendanceMap.map((k, v) => MapEntry(k.toString(), v));
      await prefs.setString(_getKey(dateStr), jsonEncode(stringMap));
    } catch (e) {
      debugPrint("Error saving attendance: $e");
    }
  }

  static Future<Map<int, String>> getAttendance(String dateStr) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonStr = prefs.getString(_getKey(dateStr));
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(jsonStr);
        final Map<int, String> result = {};
        decoded.forEach((key, value) {
          final int? id = int.tryParse(key);
          if (id != null) {
            result[id] = value.toString();
          }
        });
        return result;
      }
    } catch (e) {
      debugPrint("Error getting attendance: $e");
    }
    return {};
  }
}

class LabourToggleStorage {
  static const String _statusKey = 'labour_toggle_status_map';
  static const String _rateKey = 'labour_toggle_rate_map';

  static Future<Map<int, bool>> getStatusMap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? jsonStr = prefs.getString(_statusKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        Map<String, dynamic> decoded = jsonDecode(jsonStr);
        Map<int, bool> result = {};
        decoded.forEach((k, v) {
          int? id = int.tryParse(k);
          if (id != null) result[id] = v == true;
        });
        return result;
      }
    } catch (e) {
      debugPrint("Error getting labour status map: $e");
    }
    return {};
  }

  static Future<Map<int, String>> getRateMap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? jsonStr = prefs.getString(_rateKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        Map<String, dynamic> decoded = jsonDecode(jsonStr);
        Map<int, String> result = {};
        decoded.forEach((k, v) {
          int? id = int.tryParse(k);
          if (id != null) result[id] = v.toString();
        });
        return result;
      }
    } catch (e) {
      debugPrint("Error getting labour rate map: $e");
    }
    return {};
  }
}

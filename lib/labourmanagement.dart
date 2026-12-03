import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mahindra_bricks/Constant/Sizes.dart';
import 'package:mahindra_bricks/viewmodel/labour_viewmodel.dart';
import 'viewmodel/rateview_model.dart';
import 'package:provider/provider.dart';
import 'Constant/Constant_Appbar.dart';
import 'Constant/Constant_Color.dart';
import 'Constant/Constnat_Appbutton.dart';
import 'addlabour.dart';
import 'circularprogressindicator.dart';
import 'drawer.dart';
import 'labourdetail.dart';
import 'url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class Labourmanagement extends StatefulWidget {
  final Function(int)? onMenuTap;
  final int selectedIndex;

  const Labourmanagement({
    super.key,
    this.onMenuTap,
    this.selectedIndex = 3,
  });

  @override
  State<Labourmanagement> createState() => _LabourmanagementState();
}

class _LabourmanagementState extends State<Labourmanagement> {
  final TextEditingController searchController = TextEditingController();
  Map<dynamic, bool> labourStatus = {};
  Map<dynamic, String> labourBrickRate = {};

  @override
  void initState() {
    super.initState();
    _loadStoredToggleState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<LabourListViewModel>(
        context,
        listen: false,
      ).LabourApi();
    });
  }

  Future<void> _loadStoredToggleState() async {
    final statusMap = await LabourToggleStorage.getStatusMap();
    final rateMap = await LabourToggleStorage.getRateMap();
    if (mounted) {
      setState(() {
        labourStatus = statusMap;
        labourBrickRate = rateMap;
      });
    }
  }

  Future<void> _saveToggleStateForLabour(dynamic labourId, String? labourCode, String? labourName, bool status, String? rate) async {
    final statusMap = await LabourToggleStorage.getStatusMap();
    final rateMap = await LabourToggleStorage.getRateMap();

    if (labourId != null) {
      statusMap[labourId] = status;
      if (rate != null) rateMap[labourId] = rate;
    }
    if (labourCode != null && labourCode.trim().isNotEmpty) {
      statusMap[labourCode.trim().toLowerCase()] = status;
      if (rate != null) rateMap[labourCode.trim().toLowerCase()] = rate;
    }
    if (labourName != null && labourName.trim().isNotEmpty) {
      statusMap[labourName.trim().toLowerCase()] = status;
      if (rate != null) rateMap[labourName.trim().toLowerCase()] = rate;
    }

    await LabourToggleStorage.saveStatusMap(statusMap);
    await LabourToggleStorage.saveRateMap(rateMap);
  }

  bool _isLabourActive(dynamic labour) {
    if (labour.id != null && labourStatus.containsKey(labour.id)) {
      return labourStatus[labour.id]!;
    }
    String sId = labour.id?.toString() ?? '';
    if (sId.isNotEmpty && labourStatus.containsKey(sId)) {
      return labourStatus[sId]!;
    }
    String code = labour.labourCode?.toString().trim().toLowerCase() ?? '';
    if (code.isNotEmpty && labourStatus.containsKey(code)) {
      return labourStatus[code]!;
    }
    String name = labour.name?.toString().trim().toLowerCase() ?? '';
    if (name.isNotEmpty && labourStatus.containsKey(name)) {
      return labourStatus[name]!;
    }
    return labour.wageType?.toString().toLowerCase() == 'contract';
  }
  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<String?> _showRatePopup(dynamic labourId) async {
    TextEditingController rateController = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(horizontal: 35),
          child: Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Color(0xFFFFF9F3),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Color(0xFFD8C9BB)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Color(0xFFF7E5DF),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.business,
                        color: Color(0xFF9B3925),
                        size: 24,
                      ),
                    ),
                    SizedBox(width: Sizes.screenWidth * 0.025),
                    Expanded(
                      child: Text(
                        "Rate Per Bricks",
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF71301F),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Icon(Icons.close, size: 21),
                    ),
                  ],
                ),
                SizedBox(height: Sizes.screenHeight * 0.015),
                Divider(color: AppColor.grey),
                SizedBox(height: Sizes.screenHeight * 0.01),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Enter Rate Per Bricks",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF853D2C),
                    ),
                  ),
                ),
                SizedBox(height: Sizes.screenHeight * 0.01),
                Container(
                  height: Sizes.screenHeight * 0.055,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: Color(0xFFE6D5CC),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: Sizes.screenWidth * 0.095,
                        decoration: BoxDecoration(
                          color: Color(0xFFF8E8E3),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(10),
                            bottomLeft: Radius.circular(10),
                          ),
                        ),
                        child: Icon(
                          Icons.currency_rupee,
                          color: Color(0xFF9B3925),
                        ),
                      ),
                      SizedBox(width: Sizes.screenWidth * 0.02),
                      Expanded(
                        child: TextField(
                          controller: rateController,
                          keyboardType: TextInputType.numberWithOptions(decimal: true),
                          style: GoogleFonts.poppins(
                            fontSize: 17,
                            color: Colors.black87,
                          ),
                          decoration: InputDecoration(
                            hintText: "Enter Rate",
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(
                          right: Sizes.screenWidth * 0.025,
                        ),
                        child: Text(
                          "/ Brick",
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: Sizes.screenHeight * 0.02),
                SizedBox(
                  width: double.infinity,
                  height: Sizes.screenHeight * 0.045,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (rateController.text.trim().isEmpty) return;
                      final rateStr = rateController.text.trim();
                      final rateNum = double.tryParse(rateStr) ?? 0.0;

                      final rateVM = Provider.of<RateViewModel>(context, listen: false);
                      await rateVM.labourRateApi(
                        labourId: labourId,
                        wageType: "contract",
                        perBrickRate: rateNum,
                      );

                      if (!context.mounted) return;
                      Navigator.pop(context, rateStr);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF8D2E19),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: Text(
                      "Save Rate",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final labour = Provider.of<LabourListViewModel>(context);
    final rawLabourData = labour.labourListModel?.data;
    final searchQuery = searchController.text.trim().toLowerCase();
    final labourData = rawLabourData?.where((item) {
      if (searchQuery.isEmpty) return true;
      final name = item.name?.toString().toLowerCase() ?? '';
      final mobile = item.mobile?.toString().toLowerCase() ?? '';
      final code = item.labourCode?.toString().toLowerCase() ?? '';
      return name.contains(searchQuery) ||
          mobile.contains(searchQuery) ||
          code.contains(searchQuery);
    }).toList();
    return Scaffold(
      backgroundColor: AppColor.bodybackgroundColor,
      appBar:  const ConstantAppBar(
        title: 'Dashboard',
        showBranding: true,
        showDrawer: true,
        logoAsset: 'assets/logo.jpg',
      ),
      drawer: MahindraDrawer(
        onMenuTap: widget.onMenuTap,
        selectedIndex: widget.selectedIndex,
      ),

      body: RefreshIndicator(
        onRefresh: () async {
          await Provider.of<LabourListViewModel>(context, listen: false).LabourApi();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: Sizes.screenHeight * 0.02,),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            SizedBox(height: Sizes.screenHeight * 0.008),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: Sizes.screenWidth * 0.027,),
              child: Container(
                width: Sizes.screenWidth,
                padding: EdgeInsets.symmetric(
                  horizontal: Sizes.screenWidth * 0.037,
                  vertical: Sizes.screenHeight * 0.010,
                ),
                decoration: BoxDecoration(
                  color: AppColor.lightred,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  children: [
                    Container(
                      height: Sizes.screenHeight * 0.049,
                      width: Sizes.screenWidth * 0.107,
                      decoration: BoxDecoration(
                        color: AppColor.lightredbg,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Icon(
                        Icons.groups,
                        size: 25,
                        color: AppColor.stockUnitColor,
                      ),
                    ),
                    SizedBox(width: Sizes.screenWidth * 0.035),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Total Labour",
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColor.gey,
                          ),
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.0025,),
                        Text(
                          labour.labourListModel?.totalLabour.toString()??"",
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            height: 1.1,
                            fontWeight: FontWeight.w600,
                            color:AppColor.stockTitleColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: Sizes.screenHeight * 0.015),

            Container(
              height: Sizes.screenHeight * 0.049,
              margin: EdgeInsets.symmetric(horizontal: Sizes.screenWidth * 0.021),
              padding: EdgeInsets.symmetric(horizontal: Sizes.screenWidth * 0.027),
              decoration: BoxDecoration(
                color:AppColor.white38,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColor.grey, width: Sizes.screenWidth * 0.003),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, size: 25, color: AppColor.gey),
                  SizedBox(width: Sizes.screenWidth * 0.037),
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      onChanged: (value) {
                        setState(() {});
                      },
                      decoration: InputDecoration(
                        hintText: "Search labour name or mobile number...",
                        hintStyle: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppColor.gey,
                        ),
                        border: InputBorder.none,
                        isCollapsed: true,
                      ),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  if (searchController.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        searchController.clear();
                        setState(() {});
                      },
                      child: Icon(Icons.clear, size: 20, color: AppColor.gey),
                    ),
                ],
              ),
            ),

            SizedBox(height: Sizes.screenHeight * 0.01),

              Column(
                children: [
                  SizedBox(height: Sizes.screenHeight * 0.01875),

                  if (labour.loading)
                    Center(
                      child: Circularprogressindicator(),
                    )

                  else if (labour.errorMessage != null)
                    Center(
                      child: Column(
                        children: [
                          Text(labour.errorMessage!),
                          CustomButton(
                            text: 'Retry',
                            onPressed: labour.LabourApi,
                          ),
                        ],
                      ),
                    )
                  else if (labourData == null || labourData.isEmpty)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: Sizes.screenHeight * 0.0375,
                        ),
                        child: Text(
                          'No labour found',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: AppColor.gey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    )
                  else
                  ListView.builder(
                    itemCount: labourData.length,
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    itemBuilder: (context, index) {
                      final labour = labourData[index];
                      return Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: Sizes.screenWidth * 0.025,
                        ),
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => Labourdetail(
                                  data: labour,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            height: Sizes.screenHeight * 0.074,
                            margin: EdgeInsets.only(
                              bottom: Sizes.screenHeight * 0.01,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: Sizes.screenWidth * 0.027,
                            ),
                            decoration: BoxDecoration(
                              color: AppColor.white,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: AppColor.grey),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                GestureDetector(
                                  child: SizedBox(
                                    width: Sizes.screenWidth * 0.38,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          labour.name?.toString() ?? "N/A",
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppColor.black,
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.call,
                                              size: 13,
                                              color: AppColor.gey,
                                            ),
                                            SizedBox(
                                              width: Sizes.screenWidth * 0.009,
                                            ),
                                            Text(
                                              labour.mobile?.toString() ?? "N/A",
                                              style: GoogleFonts.poppins(
                                                fontSize: 11,
                                                color: AppColor.gey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Container(
                                  height: Sizes.screenHeight * 0.038,
                                  width: Sizes.screenWidth * 0.003,
                                  color: AppColor.grey,
                                ),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (labourStatus[labour.id] ?? false) ? "Contract" : "Daily Rate",
                                      style: GoogleFonts.poppins(
                                        fontSize: 10,
                                        color: AppColor.gey,
                                      ),
                                    ),
                                    SizedBox(
                                      height: Sizes.screenHeight * 0.002,
                                    ),
                                    Text(
                                      (labourStatus[labour.id] ?? false)
                                          ? (labourBrickRate[labour.id] != null ? "₹ ${labourBrickRate[labour.id]}" : "Contract")
                                          : "₹ ${labour.dailyRate?.toString() ?? "0"}",
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        height: 1.1,
                                        fontWeight: FontWeight.w700,
                                        color: AppColor.stockUnitColor,
                                      ),
                                    ),
                                    if (labour.totalPaid != null &&
                                        (int.tryParse(labour.totalPaid.toString()) ?? 0) > 0) ...[
                                      SizedBox(height: 2),
                                      Container(
                                        padding:  EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                        decoration: BoxDecoration(
                                          color:  Color(0xFFFFEED6),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          "Advance: ₹ ${labour.totalPaid}",
                                          style: GoogleFonts.poppins(
                                            fontSize: 8,
                                            fontWeight: FontWeight.w600,
                                            color:  Color(0xFF8E4318),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Transform.translate(
                                      offset: Offset(12, 0),
                                      child: Container(
                                        height: Sizes.screenHeight * 0.075,
                                        width: Sizes.screenWidth * 0.072,
                                        decoration: BoxDecoration(
                                          color: AppColor.lightgreen,
                                          shape: BoxShape.circle,
                                        ),
                                        child: IconButton(
                                          padding: EdgeInsets.zero,
                                          onPressed: () {
                                            if (labour.mobile != null) {
                                              CustomLauncher.call(labour.mobile.toString());
                                            }
                                          },
                                          icon: Icon(
                                            Icons.call,
                                            size: 16,
                                            color: AppColor.green,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Transform.translate(
                                      offset: Offset(15, 0),
                                      child: Transform.scale(
                                        scale: 0.60,
                                        child: Switch(
                                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          value: _isLabourActive(labour),
                                          activeColor: AppColor.green,
                                          onChanged: (value) async {
                                            if (value == true) {
                                              final rate = await _showRatePopup(labour.id);
                                              if (!mounted) return;
                                              setState(() {
                                                if (rate != null && rate.isNotEmpty) {
                                                  labourStatus[labour.id!] = true;
                                                  labourBrickRate[labour.id!] = rate;
                                                } else {
                                                  labourStatus[labour.id!] = false;
                                                }
                                              });
                                              await _saveToggleStateForLabour(
                                                labour.id,
                                                labour.labourCode,
                                                labour.name,
                                                labourStatus[labour.id!] ?? false,
                                                labourBrickRate[labour.id!],
                                              );
                                            } else {
                                              setState(() {
                                                labourStatus[labour.id!] = false;
                                              });
                                              await _saveToggleStateForLabour(
                                                labour.id,
                                                labour.labourCode,
                                                labour.name,
                                                false,
                                                null,
                                              );

                                              final rateVM = Provider.of<RateViewModel>(context, listen: false);
                                              await rateVM.labourRateApi(
                                                labourId: labour.id,
                                                wageType: "daily",
                                                dailyRate: double.tryParse(labour.dailyRate?.toString() ?? '0') ?? 0,
                                                perBrickRate: 0,
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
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
          vertical: Sizes.screenHeight * 0.010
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
                  'Labour Management',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColor.stockAmountColor,
                  ),
                ),
                Text(
                  'Management all factory labour workers',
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

            SizedBox(width: Sizes.screenWidth * 0.02),

            CustomButton(
              padding: EdgeInsets.symmetric(
                horizontal: Sizes.screenWidth * 0.01,
                vertical: Sizes.screenHeight * 0.005,
              ),
              height: Sizes.screenHeight * 0.043,
              width: Sizes.screenWidth * 0.293,
              text: 'Add Labour',
              fontSize:  12,
              fontWeight: .w500,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => Addlabour()),
                );
              },
              iconOnLeft: true,
              icon: Icons.add,
              iconSize: 18,
              iconSpacing: 2,
            ),

          ],
        ),
      ),
    );
  }
}

class LabourToggleStorage {
  static const String _statusKey = 'labour_toggle_status_map';
  static const String _rateKey = 'labour_toggle_rate_map';

  static Future<void> saveStatusMap(Map<dynamic, bool> statusMap) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      Map<String, bool> stringMap = {};
      statusMap.forEach((k, v) {
        if (k != null) stringMap[k.toString()] = v;
      });
      await prefs.setString(_statusKey, jsonEncode(stringMap));
    } catch (e) {
      debugPrint("Error saving labour status map: $e");
    }
  }

  static Future<Map<dynamic, bool>> getStatusMap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? jsonStr = prefs.getString(_statusKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        Map<String, dynamic> decoded = jsonDecode(jsonStr);
        Map<dynamic, bool> result = {};
        decoded.forEach((k, v) {
          result[k] = v == true;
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

  static Future<void> saveRateMap(Map<dynamic, String> rateMap) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      Map<String, String> stringMap = {};
      rateMap.forEach((k, v) {
        if (k != null) stringMap[k.toString()] = v;
      });
      await prefs.setString(_rateKey, jsonEncode(stringMap));
    } catch (e) {
      debugPrint("Error saving labour rate map: $e");
    }
  }

  static Future<Map<dynamic, String>> getRateMap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? jsonStr = prefs.getString(_rateKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        Map<String, dynamic> decoded = jsonDecode(jsonStr);
        Map<dynamic, String> result = {};
        decoded.forEach((k, v) {
          result[k] = v.toString();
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

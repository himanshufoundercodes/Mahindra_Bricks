 import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mahindra_bricks/Constant/Sizes.dart';
import 'package:mahindra_bricks/model/cementstock_model.dart';
import 'package:mahindra_bricks/viewmodel/addcementstock_viewmodel.dart';
import 'package:mahindra_bricks/viewmodel/cementstockview_model.dart';
import 'package:mahindra_bricks/utils/utils.dart';
import 'package:provider/provider.dart';

import 'Constant/Conctantcementstock.dart';
import 'Constant/Constant_Appbar.dart';
import 'Constant/Constant_Color.dart';
import 'Constant/Constantaddstockdailog.dart';
import 'Constant/Constantcustomecalender.dart';
import 'Constant/Constantheader.dart';
import 'Constant/customerecordcementusage.dart';
import 'circularprogressindicator.dart';

class Addcementstock extends StatefulWidget {
  Addcementstock({super.key});

  @override
  State<Addcementstock> createState() => _AddcementstockState();
}

class _AddcementstockState extends State<Addcementstock> {
  final TextEditingController textController = TextEditingController();

  DateTime selectedDate = DateTime.now();
  String formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')} "
        "${[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ][date.month - 1]} ${date.year}";
  }
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CementStockViewModel>(
        context,
        listen: false,
      ).cementStockApi(selectedDate);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cementStock = Provider.of<CementStockViewModel>(context);
    return Scaffold(
      backgroundColor: AppColor.bodybackgroundColor,

      appBar: const ConstantAppBar(
        title: 'Dashboard',
        showBranding: true,
        showBackButton: true,
        logoAsset: 'assets/logo.jpg',
      ),
      body: RefreshIndicator(
        color: AppColor.stockAmountColor,
        backgroundColor: Colors.white,
        displacement: 30,
        onRefresh: () async {
          await Provider.of<CementStockViewModel>(
            context,
            listen: false,
          ).cementStockApi(selectedDate);
        },
        child: cementStock.loading
            ? Center(
          child: Transform.translate(
            offset: Offset(0, -105),
            child: Circularprogressindicator(),
          ),
        ):
        SingleChildScrollView(
          physics:  AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              SizedBox(height: Sizes.screenHeight * 0.012),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: Sizes.screenWidth * 0.03,
                  vertical: Sizes.screenHeight * 0.012,
                ),                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cement Stock',
                            maxLines: 1,
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColor.stockUnitColor,
                              letterSpacing: -0.3,
                              height: 1.2,
                            ),
                          ),
                          SizedBox(height: Sizes.screenHeight * 0.0025),
                          Text(
                            'Manage your cement stock and usage',
                            maxLines: 1,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color:AppColor.gey,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(width: Sizes.screenWidth * 0.02),

                    InkWell(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) {
                            return Dialog(
                              child: CustomCalendar(
                                isRange: false,
                                selectedDate: selectedDate,
                                maxDate: DateTime.now(),
                                onDateSelected: (date) {
                                  final now = DateTime.now();
                                  final today = DateTime(now.year, now.month, now.day);
                                  final selectedDay = DateTime(date.year, date.month, date.day);

                                  if (selectedDay.isAfter(today)) {
                                    Utils.showErrorMessage(context, 'Future date not allowed');
                                    return;
                                  }

                                  setState(() {
                                    selectedDate = date;
                                  });

                                  Navigator.pop(context);

                                  Provider.of<CementStockViewModel>(
                                    context,
                                    listen: false,
                                  ).cementStockApi(selectedDate);
                                },
                              ),
                            );
                          },
                        );
                      },
                      child: Container(
                        height: Sizes.screenHeight * 0.036,
                        padding: EdgeInsets.symmetric(
                          horizontal: Sizes.screenWidth * 0.015,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.bgback,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColor.grey,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_month,
                              size: 12,
                              color: AppColor.stockUnitColor,
                            ),
                            SizedBox(width: Sizes.screenWidth * 0.0075),
                            Text(
                              formatDate(selectedDate),
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColor.stockUnitColor,
                              ),
                            ),
                            SizedBox(width: Sizes.screenWidth * 0.005),
                            Icon(
                              Icons.keyboard_arrow_down,
                              size: 15,
                              color: AppColor.stockUnitColor,
                            ),
                          ],
                        ),
                      ),
                    )
                  ],
                ),
              ),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.42,
                children: [
                  CementStockCard(
                    title: 'Current Stock',
                    value: '${cementStock.cementStockModel?.summary?.current_stock.toString()} bags',
                    icon: Icons.inventory_2_outlined,
                    backgroundColor: AppColor.bgback,
                    iconColor: AppColor.stockUnitColor,
                    valueColor: AppColor.stockUnitColor,
                    imagePath: 'assets/r1.png',
                  ),

                  CementStockCard(
                    title: "Today's Stock In",
                    value: '${cementStock.cementStockModel?.summary?.today_stock_in.toString()} bags',
                    icon: Icons.download,
                    backgroundColor: AppColor.lightyellow,
                    iconColor: AppColor.yellow,
                    valueColor: AppColor.stockUnitColor,
                  ),

                  CementStockCard(
                    title: "Today's Used",
                    value: '${cementStock.cementStockModel?.summary?.today_used.toString()} bags',
                    icon: Icons.trending_up,
                    backgroundColor:AppColor.lightgreen,
                    iconColor: AppColor.green,
                    valueColor: AppColor.green,
                  ),

                  CementStockCard(
                    title: 'Closing Stock (Today)',
                    value: '${cementStock.cementStockModel?.summary?.closing_stock.toString()} bags',
                    icon: Icons.calendar_month,
                    backgroundColor: AppColor.blueverylight,
                    iconColor: AppColor.blue,
                    valueColor: AppColor.blue,
                    subtitle: '(Current Stock + Stock In - Used)',
                  ),
                ],
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {},
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: Sizes.screenWidth * 0.025,
                            ),
                            child: Container(
                              height: Sizes.screenHeight * 0.055,
                              padding: EdgeInsets.symmetric(
                                horizontal: Sizes.screenWidth * 0.02,
                              ),
                              decoration: BoxDecoration(
                                color: Color(0xFFC9251B),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.add_circle,
                                    color: AppColor.white,
                                    size: 28,
                                  ),
                                  SizedBox(width: Sizes.screenWidth * 0.015),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        showDialog(
                                          context: context,
                                          builder: (dialogContext) {
                                            return CustomAddStockDialog(
                                            );
                                          },
                                        );
                                      },
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Add New Stock',
                                            maxLines: 1,
                                            style: GoogleFonts.poppins(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: AppColor.white,
                                            ),
                                          ),
                                          Text(
                                            'Record cement received',
                                            maxLines: 1,
                                            style: GoogleFonts.poppins(
                                              fontSize: 8,
                                              color: AppColor.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(width: Sizes.screenWidth * 0.02),

                      Expanded(
                        child: GestureDetector(
                          onTap: () {},
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: Sizes.screenWidth * 0.025,
                            ),
                            child: Container(
                              height: Sizes.screenHeight * 0.060,
                              padding: EdgeInsets.symmetric(
                                horizontal: Sizes.screenWidth * 0.02,
                              ),
                              decoration: BoxDecoration(
                                color: Color(0xFFFFEDE8),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.description,
                                    color: AppColor.stockUnitColor,
                                    size: 23,
                                  ),
                                  SizedBox(width: Sizes.screenWidth * 0.015),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        showDialog(
                                          context: context,
                                          builder: (dialogContext) {
                                            return Customerecordcementusage(
                                            );
                                          },
                                        );
                                      },
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Record Cement Usage',
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w600,
                                              color:AppColor.stockUnitColor,
                                            ),
                                          ),
                                          Text(
                                            'Record cement used',
                                            maxLines: 1,
                                            style: GoogleFonts.poppins(
                                              fontSize: 9,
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
                          ),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: Sizes.screenHeight * 0.017),

                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Sizes.screenWidth * 0.025,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Color(0xFFFFFCFA),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Color(0xFFF5EDE7),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Today's Activity",
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColor.stockTitleColor,
                            ),
                          ),

                          SizedBox(height: Sizes.screenHeight * 0.01),

                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: Sizes.screenWidth * 0.0175,
                              vertical: Sizes.screenHeight * 0.00875,
                            ),
                            decoration: BoxDecoration(
                              color: AppColor.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColor.grey,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  height: Sizes.screenHeight * 0.056,
                                  width: Sizes.screenWidth * 0.085,
                                  decoration: BoxDecoration(
                                    color: Color(0xFFE6F5E9),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.move_to_inbox,
                                    color: Color(0xFF17824B),
                                    size: 19,
                                  ),
                                ),

                                SizedBox(width: Sizes.screenWidth * 0.0225),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Cement Stock Received',
                                        maxLines: 1,
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color:AppColor.black87,
                                        ),
                                      ),
                                      // Text(
                                      //   '10:30 AM',
                                      //   maxLines: 1,
                                      //   style: GoogleFonts.poppins(
                                      //     fontSize: 8,
                                      //     fontWeight: FontWeight.normal,
                                      //     color: AppColor.gey,
                                      //   ),
                                      // ),
                                    ],
                                  ),
                                ),

                                SizedBox(width: Sizes.screenWidth * 0.01),

                                Text(
                                  '+${cementStock.cementStockModel?.summary?.today_stock_in.toString()} bags',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColor.green,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: Sizes.screenHeight * 0.006),

                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: Sizes.screenWidth * 0.0175,
                              vertical: Sizes.screenHeight * 0.00875,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Color(0xFFF2EDE9),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  height: Sizes.screenHeight * 0.050,
                                  width: Sizes.screenHeight * 0.034,
                                  decoration: BoxDecoration(
                                    color: Color(0xFFFFEAE5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.trending_up,
                                    color: Color(0xFFD9362B),
                                    size: 19,
                                  ),
                                ),

                                SizedBox(width: Sizes.screenWidth * 0.0225),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Cement Used',
                                        maxLines: 1,
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color:AppColor.black87,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: Sizes.screenWidth * 0.01),

                                Text(
                                  '-${cementStock.cementStockModel?.summary?.today_used?.toString() ?? '0'} bags',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColor.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mahindra_bricks/Constant/Constant_Color.dart';

import 'Sizes.dart';

class CustomReportCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String imagePath;
  final Color backgroundColor;
  final Color iconBackgroundColor;
  final List<Map<String, String>> details;
  final VoidCallback? onTap;

  const CustomReportCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.imagePath,
    required this.backgroundColor,
    required this.iconBackgroundColor,
    required this.details,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: Sizes.screenWidth * 0.03,
          vertical: Sizes.screenHeight * 0.005,
        ),
        padding:  EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: AppColor.grey,
          ),
        ),
        child: Column(
          children: [
            // Header
            Row(
              children: [
                Container(
                  height: Sizes.screenHeight * 0.059,
                  width: Sizes.screenWidth * 0.12,
                  padding:  EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: iconBackgroundColor,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: imagePath.startsWith('http')
                      ? Image.network(
                          imagePath,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                               Icon(Icons.description, color: Color(0xFFAD2018)),
                        )
                      : Image.asset(imagePath, fit: BoxFit.contain),
                ),

                SizedBox(width: Sizes.screenWidth * 0.025),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color:  AppColor.stockUnitColor,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color:  AppColor.gey,
                        ),
                      ),
                    ],
                  ),
                ),

                 Icon(
                  Icons.chevron_right,
                  color: AppColor.stockUnitColor,
                  size: 25,
                ),
              ],
            ),

            SizedBox(height: Sizes.screenHeight * 0.01),

            // Details
            Container(
              padding: EdgeInsets.symmetric(
                vertical: Sizes.screenHeight * 0.009,
                horizontal: Sizes.screenWidth * 0.005,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.65),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: List.generate(details.length, (index) {
                  final item = details[index];

                  return Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                item["label"] ?? "",
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  color:  AppColor.gey,
                                ),
                              ),
                              SizedBox(height: Sizes.screenHeight * 0.0012),
                              Text(
                                item["value"] ?? "",
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(
                                    int.parse(
                                      item["color"] ?? "FFAD2018",
                                      radix: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (index != details.length - 1)
                          Container(
                            height: Sizes.screenHeight * 0.035,
                            width: Sizes.screenWidth * 0.0025,
                            color:  Color(0xFFE7DFDC),
                          ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'Constant/Sizes.dart';

class Productdetails extends StatefulWidget {
  const Productdetails({super.key});

  @override
  State<Productdetails> createState() => _ProductdetailsState();
}

class _ProductdetailsState extends State<Productdetails> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFFF8F3),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding:  EdgeInsets.symmetric(
                horizontal: Sizes.screenWidth * 0.025,
                vertical: Sizes.screenHeight * 0.01,
              ),
              child: Padding(
                padding:  EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Stock Management',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color:  Color(0xFF782A17),
                            ),
                          ),
                          Text(
                            'Manage your bricks and paver blocks inventory',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF66615D),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(width: Sizes.screenWidth * 0.02),
                    ElevatedButton(
                      onPressed: () {
                        // Add Product form open karna
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF963A20),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(
                          horizontal: Sizes.screenWidth * 0.0225,
                          vertical: Sizes.screenHeight * 0.01125,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add, size: 15),
                          SizedBox(width: Sizes.screenWidth * 0.0075),
                          Text(
                            'Add Product',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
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
        ),
      ),
    );
  }
}

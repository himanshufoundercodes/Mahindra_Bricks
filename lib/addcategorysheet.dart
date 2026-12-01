import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mahindra_bricks/Constant/Constant_Color.dart';
import 'package:mahindra_bricks/Constant/Sizes.dart';
import 'package:mahindra_bricks/utils/utils.dart';
import 'package:mahindra_bricks/viewmodel/addcategoryview_model.dart';
import 'package:provider/provider.dart';

import 'Constant/Constnat_Appbutton.dart';

class AddCategorySheet extends StatefulWidget {
  AddCategorySheet({super.key});

  @override
  State<AddCategorySheet> createState() => _AddCategorySheetState();
}

class _AddCategorySheetState extends State<AddCategorySheet> {
  final TextEditingController categoryController =
  TextEditingController();
  final TextEditingController descriptionController =
  TextEditingController();

  Future<void> handleaddcategory() async {
    if (categoryController.text.trim().isEmpty) {
      Utils.showErrorMessage(context, "Please enter category name");
      return;
    }
    final viewModel = context.read<AddcategoryviewModel>();
    if (viewModel.loading) return;
    final success = await viewModel.addcategoryApi(
      categoryController.text,
      descriptionController.text,
      context,
    );
    if (!context.mounted) return;
    if (success) {
      Utils.showSuccessMessage(
        context,
        "Add Category Successfully!",
      );
      Navigator.pop(context, true);
    } else {
      Utils.showErrorMessage(
        context,
        viewModel.errorMessage ?? "Add category failed",
      );
    }
  }

  @override
  void dispose() {
    categoryController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(28, 10, 24, 24),
        decoration: BoxDecoration(
          color: Color(0xFFFFFCFA),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  height: Sizes.screenHeight * 0.005,
                  width: Sizes.screenWidth * 0.11,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              SizedBox(height: Sizes.screenHeight * 0.015),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Add Category",
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF851008),
                          ),
                        ),
                        SizedBox(height: Sizes.screenHeight * 0.0025),
                        Text(
                          "Create a new brick or paver category",
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Color(0xFF687078),
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      height: Sizes.screenHeight * 0.075,
                      width: Sizes.screenWidth * 0.080,
                      decoration: BoxDecoration(
                        color: Color(0xFFF8E9E5),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close,
                        color: AppColor.red,
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: Sizes.screenHeight * 0.02),

              RichText(
                text: TextSpan(
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.black,
                  ),
                  children: [
                    TextSpan(text: "Category Name "),
                    TextSpan(
                      text: "*",
                      style: GoogleFonts.poppins(color: AppColor.red),
                    ),
                  ],
                ),
              ),

              SizedBox(height: Sizes.screenHeight * 0.0075),

              TextField(
                controller: categoryController,
                decoration: InputDecoration(
                  hintText: "Enter category name",
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 13,
                    color: Color(0xFF858D94),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: Sizes.screenWidth * 0.03,
                    vertical: Sizes.screenHeight * 0.015,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: BorderSide(
                      color: Color(0xFFD5D8DC),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: BorderSide(
                      color: Color(0xFFD5D8DC),
                    ),
                  ),
                ),
              ),

              SizedBox(height: Sizes.screenHeight * 0.015),
              Text(
                "Description",
                style: GoogleFonts.poppins(fontSize: 14),
              ),

              SizedBox(height: Sizes.screenHeight * 0.0075),

              TextField(
                controller: descriptionController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: "Enter description (optional)",
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 13,
                    color: Color(0xFF858D94),
                  ),
                  contentPadding: EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: BorderSide(
                      color: Color(0xFFD5D8DC),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: BorderSide(
                      color: Color(0xFFD5D8DC),
                    ),
                  ),
                ),
              ),

              SizedBox(height: Sizes.screenHeight * 0.0175),
              CustomButton(
                text: 'Save Category',
                isLoading: context.watch<AddcategoryviewModel>().loading,
                onPressed: () async {
                  await handleaddcategory();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

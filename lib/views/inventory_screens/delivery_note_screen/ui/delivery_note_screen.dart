import 'package:accounting_flutter/views/inventory_screens/delivery_note_screen/widget/delivery_note_filterDialog.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/views/inventory_screens/delivery_note_screen/controller/delivery_note_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/delivery_note_screen/widget/delivert_note_product_uicard.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class DeliveryNoteScreen extends StatefulWidget {
  const DeliveryNoteScreen({super.key});

  @override
  State<DeliveryNoteScreen> createState() => _DeliveryNoteScreenState();
}

class _DeliveryNoteScreenState extends State<DeliveryNoteScreen> {
  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: "Delivery Note",
        showBackButton: true,
      ),

      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.015,
          horizontal: width * 0.05,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: height * 0.06,
                    child: SearchFieldWidget(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      hintText: 'Search Items...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        // Handle search input change
                      },
                      onClear: () {
                        // Handle clear action
                      },
                    ),
                  ),
                ),
                //filter box
                GestureDetector(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => const DeliveryNoteFilterdialog(),
                    );
                  },
                  child: Container(
                    height: height * 0.06,
                    width: width * 0.12,
                    margin: EdgeInsets.only(left: width * 0.03),
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.03,
                      vertical: height * 0.012,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      border: Border.all(
                        color: AppColors.primaryBlueColor,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Image.asset(
                        AppAssets.filter,
                        height: height * 0.023,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Consumer<DeliveryNoteController>(
                builder: (context, provider, child) {

                  return ListView.builder(
                    itemCount: provider.products.length,
                    itemBuilder: (context, index) {

                      final product = provider.products[index];
                      return Padding(
                        padding: EdgeInsets.only(top: height * 0.015),
                        child: DelivertNoteProductUicard(
                          productImage: product['productimage'],
                          productName: product['name'],
                          stock: product['stock'],
                          qty: product['qty'],
                          editOntap: () {},
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

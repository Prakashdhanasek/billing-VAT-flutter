import 'package:accounting_flutter/model/request_model/master_request_model/add_ledger_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_ledget_response_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/controller/ledger_controller.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/widgets/add_ledger_dialog.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class UpdateLedgerDialog extends StatefulWidget {
  final GetLedgerResponseModel ledger;

  const UpdateLedgerDialog({super.key, required this.ledger});

  @override
  State<UpdateLedgerDialog> createState() => _UpdateLedgerDialogState();
}

class _UpdateLedgerDialogState extends State<UpdateLedgerDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _ledgerCodeController;
  late TextEditingController _nameController;
  late TextEditingController _balanceController;
  late TextEditingController _groupController;


  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  void _initializeControllers() {
    _ledgerCodeController = TextEditingController(
      text: widget.ledger.branchName ?? '',
    );
    _nameController = TextEditingController(text: widget.ledger.title ?? '');
    _balanceController = TextEditingController(
      text: widget.ledger.id?.toString() ?? '',
    );
    _groupController = TextEditingController(text: widget.ledger.branchName ?? '');
    // Find matching LedgerType by value


   
  }

  @override
  void dispose() {
    _ledgerCodeController.dispose();
    _nameController.dispose();
    _balanceController.dispose();
    _groupController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final height = mediaQuery.size.height;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(width * 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: width * 0.06,
              offset: const Offset(0, -4),
              spreadRadius: 0,
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.only(
            left: width * 0.05,
            right: width * 0.05,
            top: height * 0.02,
            bottom: mediaQuery.viewInsets.bottom + height * 0.02,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: height * 0.01),
                  Center(
                    child: Container(
                      width: width * 0.12,
                      height: height * 0.005,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(width * 0.015),
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.02),
                  Center(
                    child: AppText(
                      text: 'Update Ledger',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.03),
                  // Ledger Code
                  TextFormField(
                    controller: _ledgerCodeController,
                    readOnly: true,
                    cursorColor: AppColors.primaryBlueColor,
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Ledger Code',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Ledger Code',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      labelStyle: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.018),
                  // Name
                  TextFormField(
                    controller: _nameController,
                    cursorColor: AppColors.primaryBlueColor,
                    inputFormatters: [CapitalizeFirstLetterFormatter()],
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Name',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Enter Name',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      labelStyle: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Name is required';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  SizedBox(height: height * 0.018),
                  // Group
                  TextFormField(
                    controller: _groupController,
                    cursorColor: AppColors.primaryBlueColor,
                    inputFormatters: [CapitalizeFirstLetterFormatter()],
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Group',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Enter Group',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      labelStyle: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Group is required';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  // Balance
                  TextFormField(
                    controller: _balanceController,
                    keyboardType: TextInputType.number,
                    cursorColor: AppColors.primaryBlueColor,
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Balance',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Enter Balance',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      labelStyle: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Balance is required';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Please enter a valid number';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.03),
                  // Buttons
                  SizedBox(
                    width: double.infinity,
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: AppColors.primaryBlueColor,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: AppText(
                              text: 'Cancel',
                              style: appTextStyle(
                                16,
                                FontWeight.w600,
                                AppColors.primaryBlueColor,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: width * 0.04),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {


                              // if (_formKey.currentState!.validate()) {
                              //   final ledgerData = AddLedgerRequestModel(
                              //     code: _ledgerCodeController.text,
                              //     title: _nameController.text,
                              //     type: _selectedType?.value,
                              //     group: _groupController.text,
                              //     balance: int.tryParse(
                              //       _balanceController.text,
                              //     ),
                              //   );

                              //   final ledgerController =
                              //       Provider.of<LedgerController>(
                              //         context,
                              //         listen: false,
                              //       );

                              //   await ledgerController.updateLedger(
                              //     context: context,
                              //     ledgerId: widget.ledger.id?.toString() ?? '',
                              //     ledgerData: ledgerData,
                              //   );

                              //   if (mounted) {
                              //     Navigator.pop(context);
                              //   }
                              // }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlueColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: AppText(
                              text: 'Update Ledger',
                              style: appTextStyle(
                                16,
                                FontWeight.w600,
                                Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: height * 0.01),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

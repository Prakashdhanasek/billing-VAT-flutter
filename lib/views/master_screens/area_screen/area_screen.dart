import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/area_screen/controller/area_controller.dart';
import 'package:accounting_flutter/views/master_screens/area_screen/widgets/add_area_dialog.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AreaScreen extends StatefulWidget {
  const AreaScreen({super.key});

  @override
  State<AreaScreen> createState() => _AreaScreenState();
}

class _AreaScreenState extends State<AreaScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AreaController>().fetchAreas(context: context);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddEditDialog({BuildContext? ctx}) {
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    if (isTablet) {
      showDialog(
        context: context,
        builder: (_) => const AddAreaDialog(),
      );
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AddAreaDialog(),
      );
    }
  }

  void _showEditDialog(BuildContext context, dynamic area) {
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    if (isTablet) {
      showDialog(
        context: context,
        builder: (_) => AddAreaDialog(area: area),
      );
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => AddAreaDialog(area: area),
      );
    }
  }

  void _showDeleteConfirmDialog(BuildContext context, int id, String areaName) {
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          backgroundColor: AppColors.whiteColor,
          title: AppText(
            text: 'Delete Area',
            style: appTextStyle(18, FontWeight.w700, AppColors.primaryTextColor),
          ),
          content: AppText(
            text: 'Are you sure you want to delete "$areaName"?',
            style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
            maxLines: null,
            overflow: TextOverflow.visible,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: AppText(
                text: 'Cancel',
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.read<AreaController>().deleteArea(
                      context: context,
                      areaId: id,
                    );
              },
              child: AppText(
                text: 'Delete',
                style: appTextStyle(14, FontWeight.w600, Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Area',
        showBackButton: true,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryBlueColor,
        onPressed: _showAddEditDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.015,
          horizontal: width * 0.05,
        ),
        child: Column(
          children: [
            SizedBox(
              height: height * 0.06,
              child: SearchFieldWidget(
                controller: _searchController,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 5,
                ),
                backgroundColor: AppColors.whiteColor,
                cursorColor: AppColors.primaryBlueColor,
                hintText: 'Search area...',
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                    spreadRadius: 0,
                  ),
                ],
                onChanged: (value) {
                  context.read<AreaController>().searchAreas(value);
                },
                onClear: () {
                  _searchController.clear();
                  context.read<AreaController>().clearSearch();
                },
              ),
            ),
            SizedBox(height: height * 0.02),
            Expanded(
              child: Consumer<AreaController>(
                builder: (context, controller, child) {
                  if (controller.isLoading) {
                    return const SizedBox.shrink();
                  }

                  if (controller.filteredAreas.isEmpty) {
                    return Center(
                      child: AppText(
                        text: 'No areas found',
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.mediumGrey,
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    backgroundColor: Colors.white,
                    color: AppColors.primaryBlueColor,
                    onRefresh: () => context
                        .read<AreaController>()
                        .fetchAreas(context: context),
                    child: ListView.builder(
                      padding: EdgeInsets.only(bottom: height * 0.1),
                      itemCount: controller.filteredAreas.length,
                      itemBuilder: (context, index) {
                        final area = controller.filteredAreas[index];
                        return _areaCard(
                          context: context,
                          areaName: area.areaName ?? 'N/A',
                          onEdit: () => _showEditDialog(context, area),
                          onDelete: () => _showDeleteConfirmDialog(
                            context,
                            area.id ?? 0,
                            area.areaName ?? '',
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _areaCard({
    required BuildContext context,
    required String areaName,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final iconSize = height * 0.055;

    return Container(
      margin: EdgeInsets.only(bottom: height * 0.015),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightGrey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.04,
          vertical: height * 0.015,
        ),
        child: Row(
          children: [
            // Icon container
            Container(
              width: iconSize,
              height: iconSize,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryBlueColor,
                    AppColors.primaryBlueColor.withOpacity(0.8),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: AppText(
                  text: areaName.isNotEmpty
                      ? areaName.substring(0, 1).toUpperCase()
                      : 'N',
                  style: appTextStyle(
                      isTablet ? 16 : 18, FontWeight.w700, Colors.white),
                ),
              ),
            ),

            SizedBox(width: width * 0.04),
            // Area name
            Expanded(
              child: AppText(
                text: areaName,
                style: appTextStyle(
                  15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
            ),
            // Edit button
            IconButton(
              icon: Icon(
                Icons.edit_outlined,
                color: AppColors.primaryBlueColor,
                size: width * 0.055,
              ),
              onPressed: onEdit,
            ),
            // Delete button
            IconButton(
              icon: Icon(
                Icons.delete_outline,
                color: Colors.red,
                size: width * 0.055,
              ),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/category_screen/controller/category_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CategoryItemScreen extends StatefulWidget {
  final int categoryId;
  final String categoryName;

  const CategoryItemScreen({
    super.key,
    required this.categoryId,
    required this.categoryName,
  });

  @override
  State<CategoryItemScreen> createState() => _CategoryItemScreenState();
}

class _CategoryItemScreenState extends State<CategoryItemScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  late CategoryController _categoryController;

  @override
  void initState() {
    super.initState();
    _categoryController = context.read<CategoryController>();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoryController>().fetchCategoryItems(
        context: context,
        categoryId: widget.categoryId,
      );
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<CategoryController>().loadMoreCategoryItems(
        context: context,
        categoryId: widget.categoryId,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    _categoryController.resetItemSearchOnDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: widget.categoryName.isEmpty ? "Category Items" : widget.categoryName,
        showBackButton: true,
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.015,
          horizontal: width * 0.05,
        ),
        child: Column(
          children: [
            // Search bar
            SizedBox(
              height: height * 0.06,
              child: SearchFieldWidget(
                controller: _searchController,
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
                  if (value.trim().isEmpty) {
                    context.read<CategoryController>().clearItemSearch(
                      context: context,
                      categoryId: widget.categoryId,
                    );
                  } else {
                    context.read<CategoryController>().searchItems(
                      context: context,
                      query: value,
                    );
                  }
                },
                onClear: () {
                  context.read<CategoryController>().clearItemSearch(
                    context: context,
                    categoryId: widget.categoryId,
                  );
                },
              ),
            ),
            SizedBox(height: height * 0.015),
            // Items list
            Expanded(
              child: Consumer<CategoryController>(
                builder: (context, provider, child) {
                  if (provider.isLoadingItems && provider.categoryItems.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (provider.categoryItems.isEmpty) {
                    return Center(
                      child: AppText(
                        text: "No items found",
                        style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
                      ),
                    );
                  }

                  return ListView.builder(
              controller: _scrollController,
              itemCount: provider.categoryItems.length + (provider.hasNextPage ? 1 : 0),
              itemBuilder: (context, index) {
                // Show loading indicator at the bottom for pagination
                if (index == provider.categoryItems.length) {
                  return const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final item = provider.categoryItems[index];

                final itemName = item.itemName ?? "";
                final itemCode = item.itemCode ?? "";
                final stock = item.stock ?? 0;
                final salesRate = item.salesRate ?? 0;

                return Container(
                  margin: EdgeInsets.only(bottom: height * 0.012),
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.035,
                    vertical: height * 0.014,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.whiteColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.lightGrey, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.inventory_2_outlined),
                      SizedBox(width: width * 0.03),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: itemName,
                              style: appTextStyle(
                                15,
                                FontWeight.w600,
                                AppColors.primaryTextColor,
                              ),
                            ),
                            SizedBox(height: height * 0.004),
                            AppText(
                              text: "Code: $itemCode | Stock: $stock",
                              style: appTextStyle(
                                12,
                                FontWeight.w600,
                                AppColors.mediumGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppText(
                        text: "$salesRate",
                        style: appTextStyle(
                          14,
                          FontWeight.w700,
                          AppColors.primaryBlueColor,
                        ),
                      ),
                    ],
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

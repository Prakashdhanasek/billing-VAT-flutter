import 'dart:convert';

import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/model/response_model/online_catalog_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/controller/online_catalog_controller.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/ui/add_catalog_item_screen.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/ui/catalog_item_detail_screen.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class OnlineCatalogScreen extends StatefulWidget {
  const OnlineCatalogScreen({super.key});

  @override
  State<OnlineCatalogScreen> createState() => _OnlineCatalogScreenState();
}

class _OnlineCatalogScreenState extends State<OnlineCatalogScreen> {
  int? _branchId;
  String? _selectedCategory;
  List<GetBranchResponseModel> _branches = [];
  Map<String, String> _imageHeaders = {};

  @override
  void initState() {
    super.initState();
    _loadAuthHeaders();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBranchesAndCatalog();
    });
  }

  Future<void> _loadAuthHeaders() async {
    final token = await SecureStorage.getAccessToken();
    if (token != null && mounted) {
      setState(() {
        _imageHeaders = {'Authorization': 'Bearer $token'};
      });
    }
  }

  Future<void> _loadBranchesAndCatalog() async {
    final branchController = context.read<BranchController>();
    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
    }
    if (mounted) {
      setState(() {
        _branches = branchController.branches;
        if (_branches.isNotEmpty && _branchId == null) {
          _branchId = _branches.first.id;
        }
      });
      if (_branchId != null) {
        context.read<OnlineCatalogController>().fetchCatalog(branchId: _branchId!);
      }
    }
  }

  void _onBranchChanged(int? branchId) {
    if (branchId == null) return;
    setState(() {
      _branchId = branchId;
      _selectedCategory = null;
    });
    context.read<OnlineCatalogController>().fetchCatalog(branchId: branchId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(title: 'Online Catalog'),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryBlueColor,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddCatalogItemScreen()),
          );
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // Branch selector
          if (_branches.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: DropdownButtonFormField<int>(
                value: _branchId,
                decoration: InputDecoration(
                  labelText: 'Branch',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                items: _branches.map((branch) {
                  return DropdownMenuItem<int>(
                    value: branch.id,
                    child: Text(
                      branch.branchName ?? 'Branch ${branch.id}',
                      style: appTextStyle(
                          14, FontWeight.w400, AppColors.primaryTextColor),
                    ),
                  );
                }).toList(),
                onChanged: _onBranchChanged,
              ),
            ),
          // Catalog content
          Expanded(
            child: Consumer<OnlineCatalogController>(
              builder: (context, controller, _) {
                if (controller.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (controller.errorMessage != null) {
                  return _buildErrorState(controller);
                }

                if (controller.catalogItems.isEmpty) {
                  return _buildEmptyState();
                }

                return _buildCatalogContent(controller);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(OnlineCatalogController controller) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 48, color: AppColors.redColor),
          const SizedBox(height: 12),
          Text(
            controller.errorMessage!,
            style: appTextStyle(14, FontWeight.w500, AppColors.darkGrey),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadBranchesAndCatalog,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
            ),
            child: Text(
              'Retry',
              style: appTextStyle(14, FontWeight.w600, AppColors.whiteColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.storefront_outlined, size: 64, color: AppColors.hintTextColor),
          const SizedBox(height: 12),
          Text(
            'No catalog items found',
            style: appTextStyle(16, FontWeight.w500, AppColors.darkGrey),
          ),
          const SizedBox(height: 4),
          Text(
            'Add items to your online catalog to display them here',
            style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCatalogContent(OnlineCatalogController controller) {
    final categories = controller.categories;

    return Column(
      children: [
        // Category filter chips
        if (categories.length > 1) _buildCategoryChips(categories),
        // Items list
        Expanded(child: _buildItemsList(controller)),
      ],
    );
  }

  Widget _buildCategoryChips(List<String> categories) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildChip('All', _selectedCategory == null, () {
              setState(() => _selectedCategory = null);
            }),
            const SizedBox(width: 8),
            ...categories.map((cat) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _buildChip(cat, _selectedCategory == cat, () {
                    setState(() => _selectedCategory = cat);
                  }),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBlueColor : AppColors.fieldColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primaryBlueColor : AppColors.borderColor,
          ),
        ),
        child: Text(
          label,
          style: appTextStyle(
            13,
            FontWeight.w500,
            selected ? AppColors.whiteColor : AppColors.primaryTextColor,
          ),
        ),
      ),
    );
  }

  Widget _buildItemsList(OnlineCatalogController controller) {
    List<OnlineCatalogItem> items;
    if (_selectedCategory != null) {
      items = controller.itemsByCategory[_selectedCategory] ?? [];
    } else {
      items = controller.catalogItems;
    }

    return RefreshIndicator(
      onRefresh: () async {
        if (_branchId != null) {
          context.read<OnlineCatalogController>().fetchCatalog(branchId: _branchId!);
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = MediaQuery.of(context).size.width;
          final crossAxisCount = screenWidth < 400 ? 4 : (screenWidth < 600 ? 5 : (screenWidth < 900 ? 6 : 8));
          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.50,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) => _buildItemCard(items[index]),
          );
        },
      ),
    );
  }

  Widget _buildCatalogImage(String imageUrl) {
    if (imageUrl.startsWith('data:image')) {
      try {
        final base64Str = imageUrl.split(',').last;
        final bytes = base64Decode(base64Str);
        return Image.memory(
          bytes,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: AppColors.fieldColor,
            child: Icon(Icons.image_not_supported,
                size: 40, color: AppColors.hintTextColor),
          ),
        );
      } catch (_) {
        return Container(
          color: AppColors.fieldColor,
          child: Icon(Icons.image_not_supported,
              size: 40, color: AppColors.hintTextColor),
        );
      }
    }
    // Handle relative paths
    final fullUrl = imageUrl.startsWith('http')
        ? imageUrl
        : '${ApiEndpoint.baseUrl}$imageUrl';
    return Image.network(
      fullUrl,
      headers: _imageHeaders,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: AppColors.fieldColor,
        child: Icon(Icons.image_not_supported,
            size: 40, color: AppColors.hintTextColor),
      ),
    );
  }

  Widget _buildItemCard(OnlineCatalogItem item) {
    // Use first variant's values if variants exist
    final hasVariants = item.variants != null && item.variants!.isNotEmpty;
    final displayPrice = hasVariants
        ? (item.variants!.first.onlinePrice ?? item.onlinePrice ?? 0)
        : (item.onlinePrice ?? 0);
    final displayMrp = hasVariants
        ? (item.variants!.first.onlineMrp ?? item.onlineMrp ?? 0)
        : (item.onlineMrp ?? 0);
    final hasDiscount = displayMrp > displayPrice && displayMrp > 0;

    return GestureDetector(
      onTap: () => _showItemDetail(item),
      child: Container(
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.borderColor.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 8,
              spreadRadius: 1,
              offset: const Offset(0, 3),
            ),
          ],
        ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          SizedBox(
            height: 80,
            width: double.infinity,
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(8)),
              child: item.images != null && item.images!.isNotEmpty
                  ? _buildCatalogImage(item.images!.first.imageUrl ?? '')
                  : Container(
                      width: double.infinity,
                      color: AppColors.fieldColor,
                      child: Icon(Icons.image_outlined,
                          size: 24, color: AppColors.hintTextColor),
                    ),
            ),
          ),

          // Details
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Name
                  Text(
                    item.onlineName ?? item.itemName ?? '',
                    style: appTextStyle(
                        11, FontWeight.w600, AppColors.primaryTextColor),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 4),

                  // Price row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                    Text(
                      '₹${displayPrice.toStringAsFixed(0)}',
                      style: appTextStyle(
                          11, FontWeight.w700, AppColors.primaryTextColor),
                    ),
                    if (hasDiscount) ...[
                      const SizedBox(width: 2),
                      Text(
                        '₹${displayMrp.toStringAsFixed(0)}',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                          null,
                          TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
                if (hasDiscount)
                  Text(
                    '${((displayMrp - displayPrice) / displayMrp * 100).toStringAsFixed(0)}% OFF',
                    style: appTextStyle(9, FontWeight.w600, AppColors.green),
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

  void _showItemDetail(OnlineCatalogItem item) {
    final controller = context.read<OnlineCatalogController>();
    List<OnlineCatalogItem> items;
    if (_selectedCategory != null) {
      items = controller.itemsByCategory[_selectedCategory] ?? [];
    } else {
      items = controller.catalogItems;
    }
    final index = items.indexOf(item);

    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black54,
        barrierDismissible: true,
        pageBuilder: (context, _, __) => CatalogItemDetailSheet(
          items: items,
          initialIndex: index >= 0 ? index : 0,
          branchId: _branchId,
        ),
        transitionsBuilder: (context, animation, _, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.3),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
            child: child,
          );
        },
      ),
    );
  }
}

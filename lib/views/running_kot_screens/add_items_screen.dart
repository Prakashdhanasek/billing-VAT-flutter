import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/kot_screens/generate_kot_screen.dart';
import 'package:accounting_flutter/views/kot_screens/widgets/menu_item_card.dart';
import 'package:accounting_flutter/views/running_kot_screens/selected_running_kot_screen.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';

class RunningKotAddItems extends StatefulWidget {
  const RunningKotAddItems({super.key});

  @override
  State<RunningKotAddItems> createState() => _RunningKotAddItemsState();
}

class _RunningKotAddItemsState extends State<RunningKotAddItems> {
  int selectedCategoryIndex = 0;

  final Map<String, dynamic> foodCategoryData = {
    'total_categories': 5,
    'categories': [
      {
        'id': 1,
        'name': 'Biryani',
        'menu_items': [
          {
            'id': 101,
            'name': 'Chicken Biryani',
            'available_count': 8,
            'price': 250,
          },
          {
            'id': 102,
            'name': 'Mutton Biryani',
            'available_count': 5,
            'price': 300,
          },
        ],
      },
      {
        'id': 2,
        'name': 'Pizza',
        'menu_items': [
          {
            'id': 201,
            'name': 'Margherita Pizza',
            'available_count': 10,
            'price': 200,
          },
          {
            'id': 202,
            'name': 'Pepperoni Pizza',
            'available_count': 0,
            'price': 250,
          },
        ],
      },
      {
        'id': 3,
        'name': 'Burger',
        'menu_items': [
          {
            'id': 301,
            'name': 'Cheese Burger',
            'available_count': 7,
            'price': 150,
          },
          {
            'id': 302,
            'name': 'Chicken Burger',
            'available_count': 4,
            'price': 180,
          },
        ],
      },
      {
        'id': 4,
        'name': 'Chinese',
        'menu_items': [
          {'id': 401, 'name': 'Fried Rice', 'available_count': 6, 'price': 180},
          {'id': 402, 'name': 'Noodles', 'available_count': 9, 'price': 150},
        ],
      },
      {
        'id': 5,
        'name': 'Desserts',
        'menu_items': [
          {
            'id': 501,
            'name': 'Chocolate Cake',
            'available_count': 3,
            'price': 120,
          },
          {'id': 502, 'name': 'Ice Cream', 'available_count': 12, 'price': 100},
        ],
      },
    ],
  };

  late final List<Map<String, dynamic>> categories;
  late final int totalMenuItems;

  @override
  void initState() {
    super.initState();
    categories = List<Map<String, dynamic>>.from(
      foodCategoryData['categories'],
    );
    totalMenuItems = categories.fold(
      0,
      (sum, cat) => sum + (cat['menu_items'] as List).length,
    );
  }

  List<Map<String, dynamic>> _getMenuItems() {
    if (selectedCategoryIndex == 0) {
      List<Map<String, dynamic>> allItems = [];
      for (var category in categories) {
        allItems.addAll(
          List<Map<String, dynamic>>.from(category['menu_items']),
        );
      }
      return allItems;
    } else {
      return List<Map<String, dynamic>>.from(
        categories[selectedCategoryIndex - 1]['menu_items'],
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;
    final menuItems = _getMenuItems();

    // Responsive layout
    bool isTablet = width > 900;
    double sidebarWidth = isTablet ? width * 0.25 : width * 0.3;
    double contentWidth = width - sidebarWidth;

    return Scaffold(
      bottomNavigationBar: itemTotalButton(),
      appBar: CustomAppBar(
        title: "Select Items",
        centerTitle: true,
        actions: [Image.asset(AppAssets.search, cacheHeight: 24)],
      ),
      body: Row(
        children: [
          // Category Section
          SizedBox(
            width: sidebarWidth,
            height: height,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  right: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade300,
                    offset: const Offset(2, 0),
                    blurRadius: 5,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: height * 0.02,
                  horizontal: width * 0.03,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Categories ${foodCategoryData["total_categories"]}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: height * 0.03),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildCategoryItem(
                              index: 0,
                              name: "All",
                              count: totalMenuItems,
                              isSelected: selectedCategoryIndex == 0,
                            ),
                            Divider(color: Colors.grey.shade200),
                            ...List.generate(categories.length, (index) {
                              final cat = categories[index];
                              final itemCount =
                                  (cat['menu_items'] as List).length;
                              return Column(
                                children: [
                                  _buildCategoryItem(
                                    index: index + 1,
                                    name: cat['name'],
                                    count: itemCount,
                                    isSelected:
                                        selectedCategoryIndex == index + 1,
                                  ),
                                  Divider(color: Colors.grey.shade200),
                                ],
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Menu Items Section
          SizedBox(
            width: contentWidth,
            height: height,
            child: Container(
              color: Colors.grey.shade50,
              padding: const EdgeInsets.all(12),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.start,
                  runAlignment: WrapAlignment.start,
                  children: List.generate(menuItems.length, (index) {
                    final item = menuItems[index];

                    // Calculate card width based on screen size
                    int crossAxisCount;
                    if (width > 1200) {
                      crossAxisCount = 4; // Tablets landscape
                    } else if (width > 900) {
                      crossAxisCount = 3; // Tablets
                    } else if (width > 600) {
                      crossAxisCount = 2; // Large phones
                    } else {
                      crossAxisCount = 2; // Small phones
                    }

                    double cardWidth =
                        (contentWidth - (crossAxisCount - 1) * 12 - 24) /
                        crossAxisCount;

                    return SizedBox(
                      width: cardWidth,
                      child: MenuItemCard(
                        imageUrl: item['image'] ?? '',
                        itemName: item['name'] ?? 'Item',
                        price: (item['price'] ?? 0).toDouble(),
                        onIncrement: () {},
                        onDecrement: () {},
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem({
    required int index,
    required String name,
    required int count,
    required bool isSelected,
  }) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedCategoryIndex = index;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.01,
          horizontal: width * 0.01,
        ),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2563EB) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.black87,
              ),
            ),
            Text(
              "($count)",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  //bottom nav bar
  Widget itemTotalButton() {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    return Container(
      width: width,
      // Remove fixed height → let content decide
      decoration: const BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey,
            offset: Offset(0, -2),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        vertical: height * 0.025, // Slightly more breathing room
        horizontal: width * 0.05,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min, // Important: only take needed height
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Items & Quantity Row
          Row(
            children: [
              AppText(
                text: "Total Qty:",
                style: appTextStyle(
                  15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              SizedBox(width: width * 0.01),
              AppText(
                text: "03",
                style: appTextStyle(
                  15,
                  FontWeight.w700,
                  AppColors.primaryTextColor,
                ),
              ),

              const Spacer(),
              AppText(
                text: "₹ 654/-",
                style: appTextStyle(
                  18,
                  FontWeight.w800,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),

          SizedBox(height: height * 0.015),

          Divider(
            color: AppColors.hintTextColor.withOpacity(0.6),
            thickness: 1,
          ),

          SizedBox(height: height * 0.01),

          // Hold & Next Buttons
           GestureDetector(
              onTap: () {
               Navigator.pushReplacement(context,
                   MaterialPageRoute(builder: (context) => SelectedRunningKotScreen(),));
              },
              child: Container(
                padding: EdgeInsets.symmetric(vertical: height * 0.018),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primaryBlueColor,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: AppText(
                    text: "Next",
                    style: appTextStyle(
                      15,
                      FontWeight.w700,
                      AppColors.whiteColor,
                    ),
                  ),
                ),
              ),
            ),

          SizedBox(height: height * 0.015),
        ],
      ),
    );
  }
}

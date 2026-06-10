import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controller/navigation_controller.dart';

class CustomBottomNavBarWithFAB extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTabChange;
  final VoidCallback onFABPressed;

  const CustomBottomNavBarWithFAB({
    super.key,
    required this.currentIndex,
    required this.onTabChange,
    required this.onFABPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        // Main Bottom Bar
        Container(
          height: 75,
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Left Items
              _buildNavItem(context, 0, AppAssets.home, 'Home'),
              _buildNavItem(context, 1, AppAssets.receipt, 'DayEnd'),

              // Center space for FAB
              const SizedBox(width: 80),

              // Right Items
              _buildNavItem(context, 3, AppAssets.settings, 'Settings'),
              _buildNavItem(context, 4, AppAssets.billGenerate, 'Print'),
            ],
          ),
        ),

        // Floating Action Button (Cube)
        Positioned(
          top: 0,   //-30
          child: GestureDetector(
            onTap: () {
              onFABPressed(); // Trigger FAB action only
            },
            child: Transform.rotate(
              angle: 2.35,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                width: currentIndex == 2 ? 70 : 60,
                height: currentIndex == 2 ? 70 : 60,
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    // BoxShadow(
                    //   color: const Color(0xFF2563EB).withOpacity(0.4),
                    //   blurRadius: 16,
                    //   offset: const Offset(0, 8),
                    // ),
                  ],
                ),
                child: Transform.rotate(
                  angle: 3.93,
                  child: Image.asset(AppAssets.billGenerate,
                  color: Colors.white,
                    cacheHeight: 25,
                    cacheWidth: 25,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavItem(BuildContext context, int index, String icon, String label) {
    final controller = context.watch<NavigationController>();
    final isSelected = controller.currentIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => controller.updateIndex(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              icon,
              color: isSelected ? const Color(0xFF2563EB) : Colors.grey[600],
              width: 25,
              height: 25,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? const Color(0xFF2563EB) : Colors.grey[600],
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
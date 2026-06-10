import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
// import 'package:accounting_flutter/widgets/custom_app_bar.dart';

class DeviceSettingsScreen extends StatefulWidget {
  const DeviceSettingsScreen({super.key});

  @override
  State<DeviceSettingsScreen> createState() => _DeviceSettingsScreenState();
}

class _DeviceSettingsScreenState extends State<DeviceSettingsScreen> {
  // Switch states (match screenshot: first 3 ON, last OFF)
  bool thermalPrinter = true;
  bool barcodeScanner = true;
  bool cashDrawer = true;
  bool customerDisplay = false;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: "Device Settings",
        showBackButton: true,
      ),
     


      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.015,
          horizontal: width * 0.05,
        ),
        child: Column(
          children: [
            _deviceTile(
              title: "Thermal Printer",
              port: "USB001",
              isOn: thermalPrinter,
              statusColor: const Color(0xFF22C55E), // green
              onChanged: (v) => setState(() => thermalPrinter = v),
            ),
            const SizedBox(height: 12),
            _deviceTile(
              title: "Barcode Scanner",
              port: "COM003",
              isOn: barcodeScanner,
              statusColor: const Color(0xFF22C55E),
              onChanged: (v) => setState(() => barcodeScanner = v),
            ),
            const SizedBox(height: 12),
            _deviceTile(
              title: "Cash Drawer",
              port: "USB002",
              isOn: cashDrawer,
              statusColor: const Color(0xFF22C55E),
              onChanged: (v) => setState(() => cashDrawer = v),
            ),
            const SizedBox(height: 12),
            _deviceTile(
              title: "Customer Display",
              port: "HDMI001",
              isOn: customerDisplay,
              statusColor: const Color(0xFFEF4444), // red
              onChanged: (v) => setState(() => customerDisplay = v),
            ),

            const Spacer(),

            // Bottom button (like screenshot)
            Align(
              alignment: Alignment.bottomRight,
              child: SizedBox(
                height: 45,
                
                child: ElevatedButton.icon(
                  onPressed: () {
                    
                  },
                  icon: const Icon(Icons.print_outlined, size: 20),
                  label: const Text(
                    "Save",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 8,
                    shadowColor: Colors.black26,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _deviceTile({
    required String title,
    required String port,
    required bool isOn,
    required Color statusColor,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left icon tile
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.print_outlined,
              color: Color(0xFF2563EB),
            ),
          ),
          const SizedBox(width: 12),

          // Title + status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:appTextStyle(14,  FontWeight.w700, AppColors.blackColor)
                  
                 
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Image.asset(
                      width: 10,
                      height: 10,
                      AppAssets.usbIcon, 
                      color: AppColors.mediumGrey,
                      
                     
                    ),

                    
                   
                    const SizedBox(width: 8),
                    Text(
                      port,
                       style:appTextStyle(12,  FontWeight.w500, AppColors.mediumGrey)
                      
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Switch (your style)
          Transform.scale(
            scale: 0.81,
            child: Switch(
              value: isOn,
              onChanged: onChanged,

              // ON state
              activeTrackColor: const Color(0xFF2563EB),
              activeColor: Colors.white,

              // OFF state
              inactiveTrackColor: const Color(0xFFE5E7EB),
              inactiveThumbColor: const Color(0xFFD1D5DB),

              // Border control
              trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.transparent;
                }
                return const Color(0xFFD1D5DB);
              }),
              trackOutlineWidth: WidgetStateProperty.all(1.5),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }
}

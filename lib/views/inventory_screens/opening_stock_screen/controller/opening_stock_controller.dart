import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:flutter/foundation.dart';

class OpeningStockController extends ChangeNotifier {

  final List<Map<String, dynamic>> _openingStockproducts = [
  {
    'productId': 'P001',
    'productimage': AppAssets.dineIn,
    'productname': 'Chicken Biryani (Regular)',
    'currentStock': '25',
    'qty': '120',
    'price': '180',
  },
  {
    'productId': 'P002',
    'productimage': AppAssets.dineIn,
    'productname': 'Mutton Biryani',
    'currentStock': '18',
    'qty': '80',
    'price': '220',
  },
  {
    'productId': 'P003',
    'productimage': AppAssets.dineIn,
    'productname': 'Veg Fried Rice',
    'currentStock': '40',
    'qty': '150',
    'price': '140',
  },
  {
    'productId': 'P004',
    'productimage': AppAssets.dineIn,
    'productname': 'Paneer Butter Masala',
    'currentStock': '12',
    'qty': '60',
    'price': '200',
  },
];
List<Map<String, dynamic>> get openingStockProducts => _openingStockproducts;



}
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:flutter/foundation.dart';

class BulkPriceUpdaterController extends ChangeNotifier {

  final List<Map<String, dynamic>> _bulkPriceUpdaterproducts = [
    {
      'productId': 'P001',
      'productimage': AppAssets.dineIn,
      'productname': 'Chicken Biryani (Regular)',
      'currentPrice': '₹2500',
      'stock': '120',
      'change': '10%',
    },
    {
      'productId': 'P002',
      'productimage': AppAssets.dineIn,
      'productname': 'Chicken Biryani (Large)',
      'currentPrice': '₹3200',
      'stock': '80',
      'change': '5%',
    },
    {
      'productId': 'P003',
      'productimage': AppAssets.dineIn,
      'productname': 'Veg Biryani',
      'currentPrice': '₹1800',
      'stock': '150',
      'change': '8%',
    },
    {
      'productId': 'P004',
      'productimage': AppAssets.dineIn,
      'productname': 'Mutton Biryani',
      'currentPrice': '₹3500',
      'stock': '60',
      'change': '12%',
    },
    {
      'productId': 'P005',
      'productimage': AppAssets.dineIn,
      'productname': 'Paneer Butter Masala',
      'currentPrice': '₹2200',
      'stock': '90',
      'change': '6%',
    },
    {
      'productId': 'P006',
      'productimage': AppAssets.dineIn,
      'productname': 'Butter Naan',
      'currentPrice': '₹400',
      'stock': '300',
      'change': '3%',
    },
    {
      'productId': 'P007',
      'productimage': AppAssets.dineIn,
      'productname': 'Chicken Curry',
      'currentPrice': '₹2400',
      'stock': '100',
      'change': '7%',
    },
    {
      'productId': 'P008',
      'productimage': AppAssets.dineIn,
      'productname': 'Veg Fried Rice',
      'currentPrice': '₹1600',
      'stock': '140',
      'change': '4%',
    },
    {
      'productId': 'P009',
      'productimage': AppAssets.dineIn,
      'productname': 'Chicken Fried Rice',
      'currentPrice': '₹2000',
      'stock': '110',
      'change': '9%',
    },
    {
      'productId': 'P010',
      'productimage': AppAssets.dineIn,
      'productname': 'Gulab Jamun',
      'currentPrice': '₹800',
      'stock': '200',
      'change': '2%',
    },
  ];

  List<Map<String, dynamic>> get bulkPriceUpdaterproducts => _bulkPriceUpdaterproducts;
}

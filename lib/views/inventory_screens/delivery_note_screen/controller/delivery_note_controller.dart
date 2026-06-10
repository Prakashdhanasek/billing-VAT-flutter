import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:flutter/material.dart';

class DeliveryNoteController extends ChangeNotifier {

  final List<Map<String, dynamic>> _products = [
    {
      'productimage': AppAssets.dineIn,
      'name': 'Chicken Biryani (Regular)',
      'stock': '25',
      'qty': '120',
    },
    {
      'productimage': AppAssets.dineIn,
      'name': 'Mutton Biryani',
      'stock': '18',
      'qty': '80',
    },
    {
      'productimage': AppAssets.dineIn,
      'name': 'Veg Fried Rice',
      'stock': '40',
      'qty': '150',
    },
    {
      'productimage': AppAssets.dineIn,
      'name': 'Paneer Butter Masala',
      'stock': '12',
      'qty': '60',
    },
    {
      'productimage': AppAssets.dineIn,
      'name': 'Chicken Fried Rice',
      'stock': '30',
      'qty': '140',
    },
    {
      'productimage': AppAssets.dineIn,
      'name': 'Egg Noodles',
      'stock': '22',
      'qty': '90',
    },
    {
      'productimage': AppAssets.dineIn,
      'name': 'Veg Noodles',
      'stock': '35',
      'qty': '160',
    },
    {
      'productimage': AppAssets.dineIn,
      'name': 'Butter Chicken',
      'stock': '15',
      'qty': '70',
    },
    {
      'productimage': AppAssets.dineIn,
      'name': 'Paneer Fried Rice',
      'stock': '28',
      'qty': '110',
    },
    {
      'productimage': AppAssets.dineIn,
      'name': 'Chicken Shawarma',
      'stock': '20',
      'qty': '95',
    },
  ];

  List<Map<String, dynamic>> get products => _products;
}

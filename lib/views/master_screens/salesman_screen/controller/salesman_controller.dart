import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/master_screens/salesman_screen/model/GetAllStaff_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:flutter/material.dart';

class SalesmanController extends ChangeNotifier {

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;


  List<GetAllStaff> _getAllStaff = [];
  List<GetAllStaff> get getAllStaff => _getAllStaff;

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _getAllStaff = [];
    notifyListeners();
  }

   // ---------------- GET ALL SALESMAN----------------
  Future<void> fetchAllStaff({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    _getAllStaff = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.salesmen).get();
        _getAllStaff = rows.map((r) => GetAllStaff(
          id: r.id.toString(),
          fullName: r.name,
          email: r.email,
          phone: r.mobileNumber,
          branchId: r.branchId,
        )).toList();
      } else {
        final apiProvider = ApiProvider();
        final response = await apiProvider.get(
          "/api/Account/users?role=staff",
          requiresAuth: true,
        );

        final jsonString = jsonEncode(response);
        _getAllStaff = getAllStaffFromJson(jsonString);
      }

      log("_getAllStaff count ---> ${_getAllStaff.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getAllStaff error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }



}

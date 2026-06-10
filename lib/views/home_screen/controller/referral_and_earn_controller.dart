import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/home_screen/model/GetReferralAndEarn_model.dart';
import 'package:flutter/material.dart';

class ReferralAndEarnController  extends ChangeNotifier{
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

    //FETCH ReferralAndEarn
    
  List<GetReferralAndEarn> _getReferralAndEarn = [];
  List<GetReferralAndEarn> get getReferralAndEarn => _getReferralAndEarn; 

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _getReferralAndEarn = [];
    notifyListeners();
  }

  Future<void> fetchReferralAndEarn({required BuildContext context,}) async {
    if (OfflineManager.isOffline) return;
    _isLoading = true;
    _errorMessage = null;
    _getReferralAndEarn = [];
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/Account/StoreOwner-invite-code", requiresAuth: true);

      final jsonString = jsonEncode(response);
      _getReferralAndEarn = [getReferralAndEarnFromJson(jsonString)];

      log("_getReferralAndEarn count ---> ${_getReferralAndEarn.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getReferralAndEarn error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
}
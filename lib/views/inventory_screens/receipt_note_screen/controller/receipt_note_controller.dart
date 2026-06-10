import 'package:accounting_flutter/model/response_model/master_reponse_model/get_receipt_note_response_model.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:flutter/material.dart';

class ReceiptNoteController extends ChangeNotifier {
  bool _isLoading = true;
  List<GetReceiptNoteResponseModel> _allReceiptNotes = [];
  List<GetReceiptNoteResponseModel> _filteredReceiptNotes = [];
  String _searchQuery = '';

  // Filter tracking
  String? _filterVendor;
  String? _filterRnNumber;
  String? _filterDate;
  String? _filterReference;

  // Getters
  bool get isLoading => _isLoading;
  List<GetReceiptNoteResponseModel> get filteredReceiptNotes =>
      _filteredReceiptNotes;
  List<GetReceiptNoteResponseModel> get allReceiptNotes => _allReceiptNotes;
  String get searchQuery => _searchQuery;

  bool get hasActiveFilters =>
      _filterVendor != null ||
      _filterRnNumber != null ||
      _filterDate != null ||
      _filterReference != null ||
      _searchQuery.isNotEmpty;

  Future<void> getReceiptNotes({required BuildContext context}) async {
    try {
      _setLoading(true);
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/ReceiptNote");

      if (response != null && response is List) {
        _allReceiptNotes = response
            .map((item) => GetReceiptNoteResponseModel.fromJson(item))
            .toList();
        _filteredReceiptNotes = List.from(_allReceiptNotes);
        _setLoading(false);
        LoaderOverlay.hide();
      } else {
        _allReceiptNotes = [];
        _filteredReceiptNotes = [];
        _setLoading(false);
        LoaderOverlay.hide();
      }
    } catch (e) {
      _allReceiptNotes = [];
      _filteredReceiptNotes = [];
      _setLoading(false);
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Refresh receipt notes
  Future<void> refreshReceiptNotes({required BuildContext context}) async {
    await getReceiptNotes(context: context);
  }

  // Apply filters
  void applyFilters({
    String? vendor,
    String? rnNumber,
    String? date,
    String? reference,
    String? search,
  }) {
    _filterVendor = vendor;
    _filterRnNumber = rnNumber;
    _filterDate = date;
    _filterReference = reference;
    if (search != null) {
      _searchQuery = search;
    }
    _filterReceiptNotes();
  }

  // Clear all filters
  void clearFilters() {
    _filterVendor = null;
    _filterRnNumber = null;
    _filterDate = null;
    _filterReference = null;
    _searchQuery = '';
    _filteredReceiptNotes = List.from(_allReceiptNotes);
    notifyListeners();
  }

  // Filter receipt notes based on applied filters
  void _filterReceiptNotes() {
    _filteredReceiptNotes = _allReceiptNotes.where((note) {
      // Search filter
      bool matchesSearch =
          _searchQuery.isEmpty ||
          (note.rnNumber?.toLowerCase().contains(_searchQuery.toLowerCase()) ??
              false) ||
          (note.vendorName?.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ??
              false) ||
          (note.reference?.toLowerCase().contains(_searchQuery.toLowerCase()) ??
              false);

      // Vendor filter
      bool matchesVendor =
          _filterVendor == null ||
          note.vendorName?.toLowerCase() == _filterVendor?.toLowerCase();

      // RN Number filter
      bool matchesRnNumber =
          _filterRnNumber == null ||
          (note.rnNumber?.toLowerCase().contains(
                _filterRnNumber!.toLowerCase(),
              ) ??
              false);

      // Date filter - convert both to standard format for comparison
      bool matchesDate = true;
      if (_filterDate != null && note.date != null) {
        try {
          // Convert filter date from dd/mm/yyyy to yyyy-mm-dd
          final parts = _filterDate!.split('/');
          if (parts.length == 3) {
            final day = parts[0].padLeft(2, '0');
            final month = parts[1].padLeft(2, '0');
            final year = parts[2];
            final filterDate = '$year-$month-$day';
            matchesDate = note.date!.startsWith(filterDate);
          } else {
            matchesDate = false;
          }
        } catch (e) {
          matchesDate = false;
        }
      }

      // Reference filter
      bool matchesReference =
          _filterReference == null ||
          (note.reference?.toLowerCase().contains(
                _filterReference!.toLowerCase(),
              ) ??
              false);

      return matchesSearch &&
          matchesVendor &&
          matchesRnNumber &&
          matchesDate &&
          matchesReference;
    }).toList();
    notifyListeners();
  }

  // Update search query
  void updateSearchQuery(String query) {
    _searchQuery = query;
    _filterReceiptNotes();
  }

  // Private helper method to set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}

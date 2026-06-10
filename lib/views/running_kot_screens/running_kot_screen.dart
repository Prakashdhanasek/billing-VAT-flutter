import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/kot_screens/running_kot_screen.dart'
    as table_kot;
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class RunningKotScreen extends StatefulWidget {
  const RunningKotScreen({super.key});

  @override
  State<RunningKotScreen> createState() => _RunningKotScreenState();
}

class _RunningKotScreenState extends State<RunningKotScreen> {
  final TextEditingController _searchController = TextEditingController();
  int? _selectedBranchId;
  DateTime? _fromDate = DateTime.now();
  DateTime? _toDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBranchAndFetch();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBranchAndFetch() async {
    final branchController = Provider.of<BranchController>(
      context,
      listen: false,
    );
    final kotController = Provider.of<KotController>(
      context,
      listen: false,
    );

    kotController.setUnbilledKotsSearchQuery('');

    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
    }
    if (branchController.branches.isNotEmpty && mounted) {
      final firstBranch = branchController.branches.first;
      setState(() {
        _selectedBranchId = firstBranch.id;
      });
      if (firstBranch.id != null) {
        kotController.fetchUnbilledKots(
          branchId: firstBranch.id!,
          fromDate: _fromDate != null
              ? DateFormat('yyyy-MM-dd').format(_fromDate!)
              : null,
          toDate: _toDate != null
              ? DateFormat('yyyy-MM-dd').format(_toDate!)
              : null,
        );
      }
    }
  }

  Future<void> _onRefresh() async {
    if (_selectedBranchId != null) {
      await context.read<KotController>().fetchUnbilledKots(
            branchId: _selectedBranchId!,
            fromDate: _fromDate != null
                ? DateFormat('yyyy-MM-dd').format(_fromDate!)
                : null,
            toDate: _toDate != null
                ? DateFormat('yyyy-MM-dd').format(_toDate!)
                : null,
          );
    }
  }

  String _formatTime(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final dt = DateTime.parse(dateStr);
      return DateFormat('hh:mm a').format(dt);
    } catch (_) {
      return '';
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? (_fromDate ?? now) : (_toDate ?? now),
      firstDate: DateTime(2020),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primaryBlueColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
      _onRefresh();
    }
  }

  void _clearDateFilter() {
    setState(() {
      _fromDate = null;
      _toDate = null;
    });
    _onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    final orientation = MediaQuery.of(context).orientation;
    final isTablet = width > 600;
    final isLandscape = orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: CustomAppBar(
        title: "KOTs",
        centerTitle: true,
        actions: [
          Consumer<BranchController>(
            builder: (context, branchController, child) {
              if (branchController.branches.isEmpty) {
                return const SizedBox.shrink();
              }
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _selectedBranchId,
                    isDense: true,
                    icon: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primaryBlueColor,
                      size: 18,
                    ),
                    selectedItemBuilder: (context) {
                      return branchController.branches.map((branch) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.store_rounded,
                              size: 14,
                              color: AppColors.primaryBlueColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              branch.branchName ?? 'Branch',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryBlueColor,
                              ),
                            ),
                          ],
                        );
                      }).toList();
                    },
                    items: branchController.branches.map((branch) {
                      return DropdownMenuItem<int>(
                        value: branch.id,
                        child: Text(
                          branch.branchName ?? 'Branch',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedBranchId = value;
                        });
                        final kotCtrl = context.read<KotController>();
                        kotCtrl.setUnbilledKotsSearchQuery('');
                        _searchController.clear();
                        kotCtrl.fetchUnbilledKots(
                          branchId: value,
                          fromDate: _fromDate != null
                              ? DateFormat('yyyy-MM-dd').format(_fromDate!)
                              : null,
                          toDate: _toDate != null
                              ? DateFormat('yyyy-MM-dd').format(_toDate!)
                              : null,
                        );
                      }
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<KotController>(
        builder: (context, kotController, child) {
          if (kotController.isFetchingUnbilledKots) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryBlueColor,
              ),
            );
          }

          if (kotController.unbilledKotsError != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 56,
                    color: AppColors.mediumGrey.withOpacity(0.5),
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'Failed to load running KOTs',
                    style: appTextStyle(
                      15,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _onRefresh,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Retry',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            );
          }

          final allKots = kotController.unbilledKots;
          final filteredKots = kotController.filteredUnbilledKots;

          return RefreshIndicator(
            onRefresh: _onRefresh,
            color: AppColors.primaryBlueColor,
            child: Column(
              children: [
                // Header section
                Container(
                  color: AppColors.whiteColor,
                  padding: EdgeInsets.fromLTRB(
                    width * 0.025,
                    height * 0.008,
                    width * 0.025,
                    height * 0.008,
                  ),
                  child: Column(
                    children: [
                      // Search
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            kotController.setUnbilledKotsSearchQuery(value);
                          },
                          style: appTextStyle(
                            14,
                            FontWeight.w500,
                            AppColors.primaryTextColor,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search KOT, table, invoice, customer...',
                            hintStyle: appTextStyle(
                              13,
                              FontWeight.w400,
                              AppColors.mediumGrey,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: AppColors.mediumGrey,
                              size: 20,
                            ),
                            suffixIcon: kotController
                                    .unbilledKotsSearchQuery.isNotEmpty
                                ? GestureDetector(
                                    onTap: () {
                                      _searchController.clear();
                                      kotController
                                          .setUnbilledKotsSearchQuery('');
                                    },
                                    child: Icon(
                                      Icons.close_rounded,
                                      color: AppColors.mediumGrey,
                                      size: 20,
                                    ),
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: height * 0.006),
                      // Date Filter Row
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _pickDate(isFrom: true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _fromDate != null
                                        ? AppColors.primaryBlueColor
                                        : Colors.grey.shade300,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: 14,
                                      color: _fromDate != null
                                          ? AppColors.primaryBlueColor
                                          : AppColors.mediumGrey,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: AppText(
                                        text: _fromDate != null
                                            ? DateFormat('dd MMM yyyy')
                                                .format(_fromDate!)
                                            : 'From Date',
                                        style: appTextStyle(
                                          12,
                                          FontWeight.w500,
                                          _fromDate != null
                                              ? AppColors.primaryTextColor
                                              : AppColors.mediumGrey,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _pickDate(isFrom: false),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _toDate != null
                                        ? AppColors.primaryBlueColor
                                        : Colors.grey.shade300,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: 14,
                                      color: _toDate != null
                                          ? AppColors.primaryBlueColor
                                          : AppColors.mediumGrey,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: AppText(
                                        text: _toDate != null
                                            ? DateFormat('dd MMM yyyy')
                                                .format(_toDate!)
                                            : 'To Date',
                                        style: appTextStyle(
                                          12,
                                          FontWeight.w500,
                                          _toDate != null
                                              ? AppColors.primaryTextColor
                                              : AppColors.mediumGrey,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (_fromDate != null || _toDate != null) ...[
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: _clearDateFilter,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: Colors.red.shade400,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: height * 0.006),
                      // KOT Count
                      Row(
                        children: [
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.primaryBlueColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: AppText(
                              text: '${allKots.length} KOTs',
                              style: appTextStyle(
                                11,
                                FontWeight.w600,
                                AppColors.primaryBlueColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // KOT Grid
                Expanded(
                  child: filteredKots.isEmpty
                      ? ListView(
                          children: [
                            SizedBox(height: height * 0.2),
                            Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.receipt_long_outlined,
                                    size: 56,
                                    color:
                                        AppColors.mediumGrey.withOpacity(0.4),
                                  ),
                                  const SizedBox(height: 12),
                                  AppText(
                                    text: allKots.isEmpty
                                        ? 'No running KOTs'
                                        : 'No matching KOTs',
                                    style: appTextStyle(
                                      14,
                                      FontWeight.w500,
                                      AppColors.mediumGrey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : GridView.builder(
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 20 : width * 0.025,
                            vertical: isTablet ? 16 : height * 0.008,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: isTablet
                                ? (isLandscape ? 5 : 4)
                                : (isLandscape ? 4 : 3),
                            crossAxisSpacing: isTablet ? 14 : 6,
                            mainAxisSpacing: isTablet ? 14 : 6,
                            childAspectRatio: isTablet
                                ? (isLandscape ? 1.15 : 0.95)
                                : (isLandscape ? 1.0 : 0.9),
                          ),
                          itemCount: filteredKots.length,
                          itemBuilder: (context, index) {
                            final kot = filteredKots[index];
                            return _buildKotCard(
                              kot: kot,
                              width: width,
                              height: height,
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildKotCard({
    required UnbilledKot kot,
    required double width,
    required double height,
  }) {
    final isPaid = (kot.paymentStatus ?? '').toLowerCase() == 'paid';
    final itemCount = kot.items?.length ?? 0;
    final orientation = MediaQuery.of(context).orientation;
    final isTablet = width > 600;
    final isLandscape = orientation == Orientation.landscape;
    final double iconSize = isTablet ? 12 : 11;
    final double labelFs = isTablet ? 11 : 10;
    final double valueFs = isTablet ? 13 : 12;
    final double badgeFs = isTablet ? 10 : 9;
    final double badgeIconSize = isTablet ? 11 : 10;
    final double cardBadgeSize = isTablet ? 34 : 32;
    final double badgeFontSize = isTablet ? 10 : 10;
    final EdgeInsets cardPad = isTablet
        ? const EdgeInsets.all(10)
        : const EdgeInsets.fromLTRB(8, 8, 8, 6);

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => table_kot.RunningKotScreen(
              branchId: _selectedBranchId,
              kotId: kot.kotId,
            ),
          ),
        );
        if (result == true) {
          _onRefresh();
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(isTablet ? 14 : 10),
          border: Border.all(
            color: Colors.grey.shade200,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: cardPad,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // ── Top section ──────────────────────────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Table badge + KOT No
                  Row(
                    children: [
                      Container(
                        width: cardBadgeSize,
                        height: cardBadgeSize,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.orange.shade100,
                              Colors.orange.shade50,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(isTablet ? 10 : 8),
                        ),
                        child: Center(
                          child: AppText(
                            text: kot.tableName ?? '-',
                            style: appTextStyle(
                              badgeFontSize,
                              FontWeight.w700,
                              Colors.orange.shade700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: kot.kotNo ?? 'KOT',
                              style: appTextStyle(
                                valueFs,
                                FontWeight.w700,
                                AppColors.primaryTextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (isTablet) ...[
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isPaid
                                      ? AppColors.green.withOpacity(0.1)
                                      : Colors.orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: AppText(
                                  text: kot.paymentStatus ?? 'Unknown',
                                  style: appTextStyle(
                                    badgeFs,
                                    FontWeight.w600,
                                    isPaid ? AppColors.green : Colors.orange,
                                  ),
                                ),
                              ),
                            ] else if (kot.invoiceNumber != null &&
                                kot.invoiceNumber!.isNotEmpty) ...[
                              AppText(
                                text: kot.invoiceNumber!,
                                style: appTextStyle(
                                  9,
                                  FontWeight.w600,
                                  AppColors.primaryBlueColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isTablet ? 6 : 3),
                  // Customer
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: iconSize,
                        color: AppColors.mediumGrey,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: AppText(
                          text: kot.customerName ?? 'Walk-in',
                          style: appTextStyle(
                            labelFs,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isTablet ? 4 : 2),
                  // Order type
                  Row(
                    children: [
                      Icon(
                        Icons.restaurant_outlined,
                        size: iconSize,
                        color: AppColors.mediumGrey,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: AppText(
                          text: kot.orderTypeName ?? '-',
                          style: appTextStyle(
                            labelFs,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // ── Bottom section ────────────────────────────────────
              Column(
                children: [
                  Divider(
                    height: isTablet ? 10 : 6,
                    color: Colors.grey.shade200,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: AppText(
                          text: '₹${(kot.total ?? 0).toStringAsFixed(0)}',
                          style: appTextStyle(
                            valueFs,
                            FontWeight.w800,
                            AppColors.primaryTextColor,
                          ),
                        ),
                      ),
                      if (!isTablet)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isPaid
                                ? AppColors.green.withOpacity(0.1)
                                : Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: AppText(
                            text: kot.paymentStatus ?? 'Unknown',
                            style: appTextStyle(
                              badgeFs,
                              FontWeight.w600,
                              isPaid ? AppColors.green : Colors.orange,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: isTablet ? 4 : 2),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: badgeIconSize,
                        color: AppColors.mediumGrey,
                      ),
                      const SizedBox(width: 3),
                      AppText(
                        text: _formatTime(kot.createdAt),
                        style: appTextStyle(
                          badgeFs,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.receipt_outlined,
                        size: badgeIconSize,
                        color: AppColors.mediumGrey,
                      ),
                      const SizedBox(width: 3),
                      AppText(
                        text: '$itemCount items',
                        style: appTextStyle(
                          badgeFs,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

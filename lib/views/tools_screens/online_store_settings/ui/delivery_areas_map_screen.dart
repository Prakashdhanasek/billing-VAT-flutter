import 'dart:async';

import 'package:accounting_flutter/model/response_model/delivery_area_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/controller/online_store_settings_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

class DeliveryAreasMapScreen extends StatefulWidget {
  final int branchId;
  const DeliveryAreasMapScreen({super.key, required this.branchId});

  @override
  State<DeliveryAreasMapScreen> createState() => _DeliveryAreasMapScreenState();
}

class _DeliveryAreasMapScreenState extends State<DeliveryAreasMapScreen> {
  final Completer<GoogleMapController> _mapController = Completer();
  bool _mapReady = false;
  bool _isLoading = true;
  List<DeliveryAreaModel> _areas = [];
  Set<Circle> _circles = {};
  Set<Marker> _markers = {};
  LatLng _initialPosition = const LatLng(10.0159, 76.3419);
  Map<String, dynamic>? _branchInfo;
  int _totalAreas = 0;
  int _activeAreas = 0;
  int _areasWithGps = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMapData();
    });
  }

  @override
  void dispose() {
    if (_mapController.isCompleted) {
      _mapController.future.then((c) => c.dispose());
    }
    super.dispose();
  }

  Future<void> _loadMapData() async {
    final branchId = widget.branchId;
    if (!mounted) return;

    final controller = context.read<OnlineStoreSettingsController>();
    await controller.fetchDeliveryAreasMap(branchId: branchId);
    if (!mounted) return;

    final areas = controller.mapAreas;
    final circles = _buildCircles(areas);
    final markers = _buildMarkers(areas);
    final initialPosition = _computeInitialPosition(areas);

    setState(() {
      _areas = areas;
      _circles = circles;
      _markers = markers;
      _initialPosition = initialPosition;
      _branchInfo = controller.branchInfo;
      _totalAreas = controller.totalAreas;
      _activeAreas = controller.activeAreas;
      _areasWithGps = controller.areasWithGps;
      _isLoading = false;
    });

    if (_mapReady && areas.length > 1) {
      _fitMapToAreas(areas);
    }
  }

  Set<Circle> _buildCircles(List<DeliveryAreaModel> areas) {
    final circles = <Circle>{};
    for (final area in areas) {
      if (area.latitude == null || area.longitude == null) continue;
      final center = LatLng(area.latitude!, area.longitude!);
      final isActive = area.isActive ?? false;
      final radiusMeters = (area.radiusKm ?? 5.0) * 1000;
      final color = isActive ? AppColors.primaryBlueColor : Colors.grey;

      circles.add(
        Circle(
          circleId: CircleId('area_${area.id}'),
          center: center,
          radius: radiusMeters,
          fillColor: color.withOpacity(0.15),
          strokeColor: color.withOpacity(0.6),
          strokeWidth: 2,
        ),
      );
    }
    return circles;
  }

  Set<Marker> _buildMarkers(List<DeliveryAreaModel> areas) {
    final markers = <Marker>{};
    for (final area in areas) {
      if (area.latitude == null || area.longitude == null) continue;
      final center = LatLng(area.latitude!, area.longitude!);
      final isActive = area.isActive ?? false;

      markers.add(
        Marker(
          markerId: MarkerId('marker_${area.id}'),
          position: center,
          infoWindow: InfoWindow(
            title: area.areaName ?? '',
            snippet:
                '₹${(area.deliveryCharge ?? 0).toStringAsFixed(0)} delivery • ₹${(area.handlingFee ?? 0).toStringAsFixed(0)} handling • ${area.estimatedDeliveryMinutes ?? 0} min • ${(area.radiusKm ?? 0).toStringAsFixed(1)} km',
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            isActive
                ? BitmapDescriptor.hueAzure
                : BitmapDescriptor.hueOrange,
          ),
        ),
      );
    }
    return markers;
  }

  LatLng _computeInitialPosition(List<DeliveryAreaModel> areas) {
    final areasWithCoords = areas
        .where((a) => a.latitude != null && a.longitude != null)
        .toList();

    if (areasWithCoords.isEmpty) return const LatLng(10.0159, 76.3419);

    if (areasWithCoords.length == 1) {
      return LatLng(
        areasWithCoords.first.latitude!,
        areasWithCoords.first.longitude!,
      );
    }

    double minLat = 90, maxLat = -90, minLng = 180, maxLng = -180;
    for (final area in areasWithCoords) {
      final lat = area.latitude!;
      final lng = area.longitude!;
      if (lat < minLat) minLat = lat;
      if (lat > maxLat) maxLat = lat;
      if (lng < minLng) minLng = lng;
      if (lng > maxLng) maxLng = lng;
    }

    return LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2);
  }

  void _onMapCreated(GoogleMapController controller) {
    if (!_mapController.isCompleted) {
      _mapController.complete(controller);
    }
    _mapReady = true;
    if (_areas.length > 1) {
      _fitMapToAreas(_areas);
    }
  }

  Future<void> _fitMapToAreas(List<DeliveryAreaModel> areas) async {
    if (!_mapReady) return;

    final areasWithCoords = areas
        .where((a) => a.latitude != null && a.longitude != null)
        .toList();

    if (areasWithCoords.length <= 1) return;

    double minLat = 90, maxLat = -90, minLng = 180, maxLng = -180;
    for (final area in areasWithCoords) {
      final lat = area.latitude!;
      final lng = area.longitude!;
      if (lat < minLat) minLat = lat;
      if (lat > maxLat) maxLat = lat;
      if (lng < minLng) minLng = lng;
      if (lng > maxLng) maxLng = lng;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    final mapCtrl = await _mapController.future;
    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) {
      mapCtrl.animateCamera(CameraUpdate.newLatLngBounds(bounds, 60));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        title: 'Delivery Areas Map',
        centerTitle: true,
        callback: () => Navigator.pop(context),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.primaryBlueColor,
        ),
      );
    }

    if (_areas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.map_outlined, size: 56, color: AppColors.mediumGrey),
            const SizedBox(height: 12),
            AppText(
              text: 'No delivery areas with coordinates',
              style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
            ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: _initialPosition,
            zoom: _areas.length == 1 ? 12 : 11,
          ),
          onMapCreated: _onMapCreated,
          circles: _circles,
          markers: _markers,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: true,
          mapToolbarEnabled: false,
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: _buildSummaryBar(),
        ),
        Positioned(
          bottom: 16,
          left: 12,
          child: _buildLegend(),
        ),
      ],
    );
  }

  Widget _buildSummaryBar() {
    final branchName = _branchInfo?['branchName'] ?? 'Branch';
    final city = _branchInfo?['city'] ?? '';
    final subtitle = city.isNotEmpty ? '$branchName, $city' : branchName;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Icon(Icons.store_outlined,
                  color: AppColors.primaryBlueColor, size: 18),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  text: subtitle,
                  style: appTextStyle(
                      13, FontWeight.w600, AppColors.primaryTextColor),
                ),
                const SizedBox(height: 2),
                AppText(
                  text:
                    '$_activeAreas active of $_totalAreas areas • $_areasWithGps with GPS',
                  style: appTextStyle(
                      11, FontWeight.w400, AppColors.mediumGrey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildLegendItem(AppColors.primaryBlueColor, 'Active'),
          const SizedBox(height: 4),
          _buildLegendItem(Colors.grey, 'Inactive'),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.15),
            border: Border.all(color: color.withOpacity(0.6), width: 2),
          ),
        ),
        const SizedBox(width: 6),
        AppText(
          text: label,
          style: appTextStyle(11, FontWeight.w500, AppColors.primaryTextColor),
        ),
      ],
    );
  }
}

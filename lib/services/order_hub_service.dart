import 'dart:async';

import 'package:accounting_flutter/model/response_model/admin_online_order_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/ui/admin_order_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:signalr_netcore/signalr_client.dart';

class OrderHubService extends ChangeNotifier {
  static const String _hubPath = '/hubs/orders';

  HubConnection? _connection;

  // Stream controller that emits whenever a new order arrives
  final StreamController<AdminOnlineOrder> _newOrderController =
      StreamController<AdminOnlineOrder>.broadcast();

  Stream<AdminOnlineOrder> get onNewOrder => _newOrderController.stream;

  HubConnectionState get state =>
      _connection?.state ?? HubConnectionState.Disconnected;

  bool get isConnected => state == HubConnectionState.Connected;

  /// Connect to the hub and join the branch group.
  Future<void> connect(int branchId) async {
    // Already connected or connecting — skip
    if (_connection != null &&
        (_connection!.state == HubConnectionState.Connected ||
            _connection!.state == HubConnectionState.Connecting)) {
      return;
    }

    try {
      final token = await SecureStorage.getAccessToken() ?? '';
      // Token must be in query string for the WebSocket upgrade step;
      // accessTokenFactory covers the negotiate HTTP step.
      // Force an explicit port in the URL string: Dart's Uri treats wss as
      // having default port 0, so signalr_netcore's `https → wss` rewrite
      // produces a URL whose parsed port is 0, and dart:io ends up dialing
      // host:0. Hard-coding :443/:80 keeps the port present after rewrite.
      final base = Uri.parse(ApiEndpoint.baseUrl);
      final port = base.hasPort ? base.port : (base.scheme == 'https' ? 443 : 80);
      final hubBase = '${base.scheme}://${base.host}:$port';
      final hubUrl =
          '$hubBase$_hubPath?access_token=${Uri.encodeComponent(token)}';

      _connection = HubConnectionBuilder()
          .withUrl(
            hubUrl,
            options: HttpConnectionOptions(
              accessTokenFactory: () async =>
                  await SecureStorage.getAccessToken() ?? '',
              skipNegotiation: false,
              transport: HttpTransportType.WebSockets,
              // Default is 2000ms — too short for the negotiate HTTP step on
              // mobile networks.
              requestTimeout: 30000,
            ),
          )
          .withAutomaticReconnect()
          .build();

      _connection!.on('NewOrder', (args) {
        if (args == null || args.isEmpty) return;
        try {
          final data = args[0];
          if (data is Map<String, dynamic>) {
            final order = AdminOnlineOrder.fromJson(data);
            _newOrderController.add(order);
            debugPrint('OrderHub: NewOrder received — ${order.orderNumber}');
            _showNewOrderAlert(data);
          }
        } catch (e) {
          debugPrint('OrderHub: Failed to parse NewOrder payload: $e');
        }
      });

      _connection!.onreconnecting(({error}) {
        debugPrint('OrderHub: Reconnecting... $error');
        notifyListeners();
      });

      _connection!.onreconnected(({connectionId}) {
        debugPrint('OrderHub: Reconnected — $connectionId');
        _joinBranch(branchId);
        notifyListeners();
      });

      _connection!.onclose(({error}) {
        debugPrint('OrderHub: Connection closed. $error');
        notifyListeners();
      });

      await _connection!.start();
      debugPrint('OrderHub: Connected — branchId: $branchId');
      await _joinBranch(branchId);
      notifyListeners();
    } catch (e) {
      debugPrint('OrderHub: Failed to connect: $e');
      try {
        await _connection?.stop();
      } catch (_) {}
      _connection = null;
    }
  }

  void _showNewOrderAlert(Map<String, dynamic> order) {
    final context = ApiProvider.navigatorKey.currentContext;
    if (context == null) return;

    final orderId = order['id'] as int? ?? 0;
    final orderNumber = order['orderNumber']?.toString() ?? '';
    final buyerName = order['buyerName']?.toString() ?? '';
    final totalAmount = (order['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final itemCount = order['itemCount'] as int? ?? 0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Row(
          children: [
            Icon(Icons.shopping_bag_outlined,
                color: AppColors.primaryBlueColor, size: 22),
            const SizedBox(width: 8),
            Text('New Order!',
                style: appTextStyle(
                    16, FontWeight.w700, AppColors.primaryTextColor)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(buyerName,
                style: appTextStyle(
                    14, FontWeight.w600, AppColors.primaryTextColor)),
            const SizedBox(height: 4),
            Text(orderNumber,
                style:
                    appTextStyle(12, FontWeight.w400, AppColors.mediumGrey)),
            const SizedBox(height: 6),
            Text(
              '₹${totalAmount.toStringAsFixed(2)}  •  $itemCount ${itemCount == 1 ? 'item' : 'items'}',
              style: appTextStyle(
                  13, FontWeight.w500, AppColors.primaryTextColor),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Dismiss',
                style: appTextStyle(
                    13, FontWeight.w500, AppColors.mediumGrey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ApiProvider.navigatorKey.currentState?.push(
                MaterialPageRoute(
                  builder: (_) => AdminOrderDetailScreen(
                    orderId: orderId,
                    orderNumber: orderNumber,
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('View Order',
                style:
                    appTextStyle(13, FontWeight.w600, AppColors.whiteColor)),
          ),
        ],
      ),
    );
  }

  Future<void> _joinBranch(int branchId) async {
    try {
      await _connection!.invoke('JoinBranch', args: [branchId.toString()]);
      debugPrint('OrderHub: Joined branch-$branchId');
    } catch (e) {
      debugPrint('OrderHub: JoinBranch failed: $e');
    }
  }

  Future<void> disconnect() async {
    try {
      await _connection?.stop();
      _connection = null;
      notifyListeners();
    } catch (e) {
      debugPrint('OrderHub: Disconnect error: $e');
    }
  }

  @override
  void dispose() {
    _newOrderController.close();
    _connection?.stop();
    super.dispose();
  }
}

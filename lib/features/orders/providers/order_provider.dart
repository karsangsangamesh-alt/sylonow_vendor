import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sylonow_vendor/core/providers/auth_provider.dart';
import 'package:sylonow_vendor/features/orders/models/order.dart';
import 'package:sylonow_vendor/features/orders/service/order_service.dart';

final ordersProvider = FutureProvider.family<List<Order>, String>((ref, status) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    throw Exception('User not authenticated');
  }

// TODO: Replace with proper logging - print('🔵 OrderProvider: Fetching orders for status: $status');
  
  try {
    final orderService = ref.watch(orderServiceProvider);
    
    final filterStatus = status == 'All' ? null : status.toLowerCase();
// TODO: Replace with proper logging - print('🔵 OrderProvider: Filter status: $filterStatus');

    final orders = await orderService.getVendorOrders(status: filterStatus);
// TODO: Replace with proper logging - print('🟢 OrderProvider: Retrieved ${orders.length} orders');
    
    return orders;
  } catch (e) {
// TODO: Replace with proper logging - print('🔴 OrderProvider: Error fetching orders: $e');
// TODO: Replace with proper logging - print('🔴 OrderProvider: Stack trace: $stackTrace');
    rethrow;
  }
});

// Provider for recent unseen orders (for home screen)
final recentUnseenOrdersProvider = FutureProvider<List<Order>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    throw Exception('User not authenticated');
  }
  
  try {
    final orderService = ref.watch(orderServiceProvider);
    
    // Get recent pending orders (last 24 hours or last 10 orders)
    final orders = await orderService.getRecentUnseenOrders(limit: 10);
    
    return orders;
  } catch (e) {
    rethrow;
  }
}); 
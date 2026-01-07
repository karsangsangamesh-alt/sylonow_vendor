import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_config.dart';
import '../models/dashboard_stats.dart';

final dashboardStatsServiceProvider = Provider<DashboardStatsService>((ref) {
  return DashboardStatsService();
});

class DashboardStatsService {
  final SupabaseClient _client = SupabaseConfig.client;

  Future<DashboardStats> getDashboardStats(String vendorId) async {
    try {
      // Get service listings count
      final serviceListingsResponse = await _client
          .from('service_listings')
          .select('id')
          .eq('vendor_id', vendorId)
          .eq('is_active', true);
      
      final totalServiceListings = serviceListingsResponse.length;

      // Get orders statistics
      final ordersResponse = await _client
          .from('orders')
          .select('*')
          .eq('vendor_id', vendorId);

      final orders = ordersResponse;
      final totalOrders = orders.length;
      
      // Calculate various metrics
      double grossSales = 0.0;
      double totalRevenue = 0.0;
      int confirmedBookings = 0;
      int cancelledBookings = 0;
      int completedBookings = 0;
      int paidBookings = 0;
      int pendingPayments = 0;
      int failedPayments = 0;
      int todayBookings = 0;
      int thisMonthBookings = 0;
      double thisMonthRevenue = 0.0;
      int upcomingBookings = 0;
      Set<String> uniqueCustomers = {};

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final thisMonth = DateTime(now.year, now.month);
      
      for (final order in orders) {
        final totalAmount = (order['total_amount'] as num?)?.toDouble() ?? 0.0;
        final status = order['status'] as String? ?? '';
        final paymentStatus = order['payment_status'] as String? ?? '';
        final bookingDate = DateTime.tryParse(order['booking_date'] as String? ?? '');
        final customerPhone = order['customer_phone'] as String? ?? '';
        final customerId = order['user_id'] as String? ?? '';

        // Add to total revenue (all orders)
        totalRevenue += totalAmount;

        // Calculate gross sales (only confirmed/completed orders)
        if (status == 'confirmed' || status == 'completed') {
          grossSales += totalAmount;
        }

        // Count by status
        switch (status.toLowerCase()) {
          case 'confirmed':
            confirmedBookings++;
            break;
          case 'cancelled':
            cancelledBookings++;
            break;
          case 'completed':
            completedBookings++;
            break;
        }

        // Count by payment status
        switch (paymentStatus.toLowerCase()) {
          case 'paid':
          case 'completed':
            paidBookings++;
            break;
          case 'pending':
            pendingPayments++;
            break;
          case 'failed':
            failedPayments++;
            break;
        }

        // Track unique customers (using phone or user_id)
        if (customerId.isNotEmpty) {
          uniqueCustomers.add(customerId);
        } else if (customerPhone.isNotEmpty) {
          uniqueCustomers.add(customerPhone);
        }

        // Time-based calculations
        if (bookingDate != null) {
          final bookingDateOnly = DateTime(bookingDate.year, bookingDate.month, bookingDate.day);
          
          // Today's bookings
          if (bookingDateOnly == today) {
            todayBookings++;
          }

          // This month's bookings and revenue
          if (bookingDate.year == thisMonth.year && bookingDate.month == thisMonth.month) {
            thisMonthBookings++;
            thisMonthRevenue += totalAmount;
          }

          // Upcoming bookings (future dates with confirmed status)
          if (bookingDate.isAfter(now) && status == 'confirmed') {
            upcomingBookings++;
          }
        }
      }

      // Calculate average booking value
      final avgBookingValue = totalOrders > 0 ? totalRevenue / totalOrders : 0.0;

      return DashboardStats(
        vendorId: vendorId,
        totalBookings: totalOrders,
        confirmedBookings: confirmedBookings,
        cancelledBookings: cancelledBookings,
        completedBookings: completedBookings,
        totalRevenue: totalRevenue,
        pendingRevenue: totalRevenue - grossSales, // Revenue from pending/unconfirmed orders
        grossSales: grossSales,
        paidBookings: paidBookings,
        pendingPayments: pendingPayments,
        failedPayments: failedPayments,
        todayBookings: todayBookings,
        thisMonthBookings: thisMonthBookings,
        thisMonthRevenue: thisMonthRevenue,
        upcomingBookings: upcomingBookings,
        avgBookingValue: avgBookingValue,
        totalCustomers: uniqueCustomers.length,
        totalTheaters: totalServiceListings, // Using service listings as "theaters" for home screen
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      if (kDebugMode) {
        print('🔴 Error fetching dashboard stats: $e');
      }
      // Return empty stats on error
      return DashboardStats(
        vendorId: vendorId,
        totalBookings: 0,
        confirmedBookings: 0,
        cancelledBookings: 0,
        completedBookings: 0,
        totalRevenue: 0.0,
        pendingRevenue: 0.0,
        grossSales: 0.0,
        paidBookings: 0,
        pendingPayments: 0,
        failedPayments: 0,
        todayBookings: 0,
        thisMonthBookings: 0,
        thisMonthRevenue: 0.0,
        upcomingBookings: 0,
        avgBookingValue: 0.0,
        totalCustomers: 0,
        totalTheaters: 0,
        lastUpdated: DateTime.now(),
      );
    }
  }

  Future<int> getServiceListingsCount(String vendorId) async {
    try {
      final response = await _client
          .from('service_listings')
          .select('id')
          .eq('vendor_id', vendorId)
          .eq('is_active', true);
      
      return response.length;
    } catch (e) {
      if (kDebugMode) {
        print('🔴 Error fetching service listings count: $e');
      }
      return 0;
    }
  }
}
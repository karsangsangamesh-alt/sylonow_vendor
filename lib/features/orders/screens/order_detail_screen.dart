import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:heroicons/heroicons.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../service_addon/models/service_addon.dart';
import '../../service_addon/providers/service_addon_provider.dart';
import '../../service_addon/services/service_addon_service.dart';
import '../../service_listings/service/service_listing_service.dart';
import '../models/order.dart';
import '../providers/order_provider.dart';
import '../service/order_service.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _isUpdatingStatus = false;
  bool _isUploadingImage = false;

  @override
  Widget build(BuildContext context) {
    final allOrders = ref.watch(ordersProvider('All'));

    return allOrders.when(
      data: (orders) {
        final order = orders.firstWhere(
          (o) => o.id == widget.orderId,
          orElse: () => throw Exception('Order not found'),
        );

        return _buildOrderDetailContent(context, order);
      },
      loading: () => const Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: _buildAppBar('Order Details'),
        body: _buildErrorState(error.toString()),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(String title) {
    return AppBar(
      backgroundColor: AppTheme.surfaceColor,
      foregroundColor: AppTheme.textPrimaryColor,
      scrolledUnderElevation: 0,
      elevation: 0,
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimaryColor,
        ),
      ),
      leading: IconButton(
        icon: const HeroIcon(HeroIcons.arrowLeft,
            color: AppTheme.textPrimaryColor),
        onPressed: () => context.pop(),
      ),
    );
  }

  Widget _buildOrderDetailContent(BuildContext context, Order order) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: _buildAppBar('Order Details'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildOrderHeader(order),
            const SizedBox(height: 16),
            _buildOrderInfo(order),
            const SizedBox(height: 16),
            _buildEventInfo(order),
            const SizedBox(height: 16),
            _buildServiceInfo(order),
            const SizedBox(height: 16),
            _buildLocationInfo(order),
            const SizedBox(height: 16),
            _buildContactInfo(order),
            if (order.specialRequirements != null &&
                order.specialRequirements!.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSpecialNotes(order),
            ],
            if (order.addOnsIds.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildAddOns(order.addOnsIds, order),
            ],
            const SizedBox(height: 24),
            _buildActionSection(order),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderHeader(Order order) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [AppTheme.cardShadow],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Service Image Display
          if (order.serviceListingId != null &&
              order.serviceListingId!.isNotEmpty)
            FutureBuilder(
              future: ref.read(serviceListingServiceProvider).getServiceListingById(order.serviceListingId!),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.dividerColor),
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                  );
                }

                if (snapshot.hasData && snapshot.data != null) {
                  final serviceListing = snapshot.data!;
                  final displayImage = serviceListing.coverPhoto ?? (serviceListing.photos.isNotEmpty ? serviceListing.photos.first : null);

                  if (displayImage != null) {
                    return Container(
                      height: 120,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.dividerColor),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: displayImage,
                          width: double.infinity,
                          height: 120,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: AppTheme.backgroundColor,
                            child: const Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: AppTheme.backgroundColor,
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.image_not_supported_outlined,
                                  size: 32,
                                  color: AppTheme.textDisabledColor,
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Image not available',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.textDisabledColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                }

                return Container(
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.dividerColor),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.image_outlined,
                        size: 32,
                        color: AppTheme.textDisabledColor,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'No image available',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textDisabledColor,
                        ),
                      ),
                    ],
                  ),
                );
              },
            )
          else
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.dividerColor),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.business_center_outlined,
                    size: 32,
                    color: AppTheme.textDisabledColor,
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Service details not available',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textDisabledColor,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${order.id.substring(0, 8).toUpperCase()}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      order.serviceTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppTheme.textSecondaryColor,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: _getStatusColor(order.status),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _getStatusText(order.status),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderInfo(Order order) {
    // Calculate order values based on ORDER_VALUE_CALCULATION.md
    final orderValuesAsync = ref.watch(orderValuesProvider(order));

    return orderValuesAsync.when(
      data: (orderValues) => Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [AppTheme.cardShadow],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Value Breakdown',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildInfoItem('Total Order Value',
                      '₹${orderValues['totalOrderValue']!.toStringAsFixed(0)}'),
                ),
                Expanded(
                  child: _buildInfoItem(
                    'Total Revenue',
                    '₹${orderValues['revenue']!.toStringAsFixed(0)}',
                    color: AppTheme.successColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildInfoItem(
                    'Your Earnings',
                    '₹${orderValues['yourEarnings']!.toStringAsFixed(0)}',
                    color: AppTheme.successColor,
                  ),
                ),
                Expanded(
                  child: _buildInfoItem(
                    'Amount to Collect',
                    '₹${orderValues['amountToCollect']!.toStringAsFixed(0)}',
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      loading: () => Container(
        width: double.infinity,
        height: 120,
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [AppTheme.cardShadow],
        ),
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stack) => Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [AppTheme.cardShadow],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Error calculating order values',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.errorColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Using fallback calculation: ₹${order.totalAmount.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventInfo(Order order) {
    // Calculate setup timeline
    final setupHours = _parseSetupTime(order.setupTime ?? '1 hr');
    DateTime bookingDateTime = order.bookingDate;

    // Parse booking time if available
    if (order.bookingTime != null && order.bookingTime!.isNotEmpty) {
      try {
        final timeParts = order.bookingTime!.split(':');
        if (timeParts.length >= 2) {
          final hours = int.parse(timeParts[0]);
          final minutes = int.parse(timeParts[1]);
          bookingDateTime = DateTime(
            order.bookingDate.year,
            order.bookingDate.month,
            order.bookingDate.day,
            hours,
            minutes,
          );
        }
      } catch (e) {
        // Use date only if parsing fails
      }
    }

    // Calculate setup times
    final setupStartTime = bookingDateTime.subtract(Duration(hours: setupHours));
    final setupEndTime = bookingDateTime;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [AppTheme.cardShadow],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.accentBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.event_outlined,
                  color: AppTheme.accentBlue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Event Information',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildFlatInfoRow(
              'Date', DateFormat('dd MMM, yyyy').format(order.bookingDate)),
          if (order.bookingTime != null) ...[
            const SizedBox(height: 12),
            _buildFlatInfoRow('Time', order.bookingTime!),
          ],
          if (order.durationHours != null) ...[
            const SizedBox(height: 12),
            _buildFlatInfoRow('Duration', '${order.durationHours} hours'),
          ],
          const SizedBox(height: 16),
          // Setup Timeline Section
          if (order.serviceListingId != null &&
              order.serviceListingId!.isNotEmpty)
            FutureBuilder(
              future: ref.read(serviceListingServiceProvider).getServiceListingById(order.serviceListingId!),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.warningColor.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.warningColor.withOpacity(0.2),
                      ),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasData && snapshot.data != null) {
                  final serviceListing = snapshot.data!;
                  final setupTime = serviceListing.setupTime ?? '1 hr';
                  final setupHours = _parseSetupTime(setupTime);

                  // Calculate setup times
                  DateTime bookingDateTime = order.bookingDate;
                  if (order.bookingTime != null && order.bookingTime!.isNotEmpty) {
                    try {
                      final timeParts = order.bookingTime!.split(':');
                      if (timeParts.length >= 2) {
                        final hours = int.parse(timeParts[0]);
                        final minutes = int.parse(timeParts[1]);
                        bookingDateTime = DateTime(
                          order.bookingDate.year,
                          order.bookingDate.month,
                          order.bookingDate.day,
                          hours,
                          minutes,
                        );
                      }
                    } catch (e) {
                      // Use date only if parsing fails
                    }
                  }

                  final setupStartTime = bookingDateTime.subtract(Duration(hours: setupHours));
                  final arrivalTime = setupStartTime.subtract(const Duration(minutes: 30));
                  final setupEndTime = bookingDateTime;

                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.backgroundColor.withOpacity(0.3),
                          AppTheme.surfaceColor.withOpacity(0.5),
                          AppTheme.backgroundColor.withOpacity(0.3),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.dividerColor.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(
                                Icons.schedule,
                                color: AppTheme.backgroundColor,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Setup Timeline',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Timeline line with connected numbers
                        Container(
                          height: 32,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Step 1 Circle
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.primaryColor.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Text(
                                    '1',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              // Connecting Line 1-2
                              Expanded(
                                child: Container(
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: AppTheme.dividerColor.withOpacity(0.6),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  margin: const EdgeInsets.symmetric(horizontal: 6),
                                ),
                              ),
                              // Step 2 Circle
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: AppTheme.warningColor,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.warningColor.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Text(
                                    '2',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              // Connecting Line 2-3
                              Expanded(
                                child: Container(
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: AppTheme.dividerColor.withOpacity(0.6),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  margin: const EdgeInsets.symmetric(horizontal: 6),
                                ),
                              ),
                              // Step 3 Circle
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: AppTheme.successColor,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.successColor.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Text(
                                    '3',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        // Time row - all times in one line with spacing
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Step 1 Time
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceColor,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppTheme.primaryColor.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                DateFormat('h:mm a').format(arrivalTime),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primaryColor,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Step 2 Time
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceColor,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppTheme.warningColor.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                DateFormat('h:mm a').format(setupStartTime),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.warningColor,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Step 3 Time
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceColor,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppTheme.successColor.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                DateFormat('h:mm a').format(setupEndTime),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.successColor,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Description row - all descriptions in one line
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Step 1 Description
                            Expanded(
                              child: const Text(
                                'Arrive at location',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondaryColor,
                                  height: 1.2,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            // Step 2 Description
                            Expanded(
                              child: const Text(
                                'Setup starts',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondaryColor,
                                  height: 1.2,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            // Step 3 Description
                            Expanded(
                              child: const Text(
                                'Setup completes',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondaryColor,
                                  height: 1.2,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.successColor.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppTheme.successColor.withOpacity(0.2),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.location_on,
                                    color: AppTheme.successColor,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'Important:',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.successColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Please arrive before Step 1 time to ensure smooth setup. Order must be completed by Step 3 time.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textPrimaryColor,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Fallback if service listing not found
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.warningColor.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.warningColor.withOpacity(0.2),
                    ),
                  ),
                  child: const Text(
                    'Setup timeline not available',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondaryColor,
                    ),
                  ),
                );
              },
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.warningColor.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.warningColor.withOpacity(0.2),
                ),
              ),
              child: const Text(
                'Setup timeline not available',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondaryColor,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildServiceInfo(Order order) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [AppTheme.cardShadow],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.accentTeal.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.room_service_outlined,
                  color: AppTheme.accentTeal,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Service Details',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            order.serviceTitle,
            style: const TextStyle(
              fontSize: 15,
              color: AppTheme.textPrimaryColor,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          if (order.serviceListingId != null &&
              order.serviceListingId!.isNotEmpty)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () =>
                    context.push('/service-listing/${order.serviceListingId}'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  textStyle: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                child: const Text('View Details',
                    style: TextStyle(color: Colors.white)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLocationInfo(Order order) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [AppTheme.cardShadow],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: AppTheme.errorColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Location',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextButton.icon(
                  onPressed: () => _openInGoogleMaps(order),
                  icon: const Icon(Icons.map,
                      size: 16, color: AppTheme.successColor),
                  label: const Text('Open Maps',
                      style: TextStyle(color: AppTheme.successColor)),
                  style: TextButton.styleFrom(
                    textStyle: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.place,
                  color: AppTheme.textSecondaryColor,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    order.venueAddress ?? 'Address not provided',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textPrimaryColor,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactInfo(Order order) {
    final shouldShowInfo = _shouldShowCustomerInfo(order);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [AppTheme.cardShadow],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.accentPurple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: AppTheme.accentPurple,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Customer Contact',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: shouldShowInfo && order.customerPhone != null
                  ? AppTheme.successColor.withOpacity(0.05)
                  : AppTheme.warningColor.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: shouldShowInfo && order.customerPhone != null
                    ? AppTheme.successColor.withOpacity(0.2)
                    : AppTheme.warningColor.withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  shouldShowInfo && order.customerPhone != null
                      ? Icons.phone_outlined
                      : Icons.lock_outline,
                  color: shouldShowInfo && order.customerPhone != null
                      ? AppTheme.successColor
                      : AppTheme.warningColor,
                  size: 18,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: shouldShowInfo && order.customerPhone != null
                      ? Text(
                          order.customerPhone!,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimaryColor,
                          ),
                        )
                      : Text(
                          _getContactRevealMessage(order),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppTheme.textSecondaryColor,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecialNotes(Order order) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [AppTheme.cardShadow],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.note_alt_outlined,
                  color: AppTheme.warningColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Special Requirements',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              order.specialRequirements!,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textPrimaryColor,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddOns(List<String> addOnIds, Order order) {
    final addOnsAsync = ref.watch(serviceAddonProvider);

    return addOnsAsync.when(
      data: (allAddOns) {
        final orderAddOns =
            allAddOns.where((addon) => addOnIds.contains(addon.id)).toList();

        if (orderAddOns.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [AppTheme.cardShadow],
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.accentPink.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.add_box_outlined,
                      color: AppTheme.accentPink,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Add-ons (${orderAddOns.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimaryColor,
                    ),
                  ),
                ],
              ),
              // Show customisation input if available
              if (order.customisationInput != null &&
                  order.customisationInput!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryColor.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppTheme.secondaryColor.withOpacity(0.2),
                        width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppTheme.secondaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: AppTheme.secondaryColor,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Customisation Text',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.secondaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '"${order.customisationInput}"',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ...orderAddOns
                  .map((addon) => _buildFlatAddonItem(addon, order))
                  .toList(),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (error, stack) => const SizedBox.shrink(),
    );
  }

  Widget _buildFlatAddonItem(ServiceAddon addon, Order order) {
    // Calculate customized price if addon is customizable and has input
    double finalPrice = addon.effectivePrice;
    String? customText = order.customisationInput;

    if (addon.isCustomizable && customText != null && customText.isNotEmpty) {
      // Character-based pricing: multiply price by character count
      int characterCount = customText.length;
      finalPrice = addon.effectivePrice * characterCount;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.dividerColor, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.primarySurface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: addon.primaryImage != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: addon.primaryImage!,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => const Icon(
                          Icons.add,
                          size: 20,
                          color: AppTheme.accentPink),
                    ),
                  )
                : const Icon(Icons.add, size: 20, color: AppTheme.accentPink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  addon.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
                const SizedBox(height: 4),
                if (addon.isCustomizable &&
                    customText != null &&
                    customText.isNotEmpty) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Custom: "$customText"',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.secondaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '₹${addon.effectivePrice.toStringAsFixed(0)} × ${customText.length} chars = ₹${finalPrice.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondaryColor,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ] else
                  Text(
                    '₹${finalPrice.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.successColor,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionSection(Order order) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [AppTheme.cardShadow],
      ),
      padding: const EdgeInsets.all(20),
      child: _buildActionButtons(order),
    );
  }

  Widget _buildActionButtons(Order order) {
    final status = order.status.toLowerCase();

    return Column(
      children: [
        // "On The Way" button - shown for confirmed orders
        if (status == 'confirmed') ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
                  _isUpdatingStatus ? null : () => _markAsOnTheWay(order),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isUpdatingStatus
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Mark As On The Way',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
        ],

        // "Scan QR Code" button - shown for orders marked as on the way
        if (status == 'on_the_way') ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _scanQRCode(order),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.qr_code_scanner, size: 18),
              label: const Text(
                'Scan QR Code',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],

        // "Start Setup" button - shown after QR verification
        if (status == 'qr_verified') ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isUpdatingStatus ? null : () => _startSetup(order),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.warningColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isUpdatingStatus
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Start Setup',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
        ],

        // Image upload and completion section - shown after setup started
        if (status == 'started') ...[
          _buildImageUploadSection(order),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (order.beforeDecorationImage != null &&
                      order.afterDecorationImage != null &&
                      !_isUpdatingStatus)
                  ? () => _completeOrder(order)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isUpdatingStatus
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Mark As Completed',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
          ),
        ],

        // Completed state
        if (status == 'completed') ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.successColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.successColor.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.check_circle,
                      color: AppTheme.successColor, size: 20),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Order Completed Successfully',
                  style: TextStyle(
                    color: AppTheme.successColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildImageUploadSection(Order order) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [AppTheme.cardShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.accentBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppTheme.accentBlue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Upload Photos',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildImageUploadCard(
                  'Before Decoration',
                  order.beforeDecorationImage,
                  () => _uploadDecorationImage(order, true),
                  canUpload: true, // Always allow before image
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildImageUploadCard(
                  'After Decoration',
                  order.afterDecorationImage,
                  () => _uploadDecorationImage(order, false),
                  canUpload: order.beforeDecorationImage !=
                      null, // Only allow after image if before exists
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImageUploadCard(
      String title, String? imageUrl, VoidCallback onTap,
      {required bool canUpload}) {
    return GestureDetector(
      onTap: _isUploadingImage || !canUpload ? null : onTap,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: canUpload
              ? AppTheme.backgroundColor
              : AppTheme.backgroundColor.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: canUpload
                ? AppTheme.dividerColor
                : AppTheme.dividerColor.withOpacity(0.5),
          ),
        ),
        child: _isUploadingImage
            ? const Center(child: CircularProgressIndicator())
            : imageUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      errorWidget: (context, url, error) => const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 32,
                            color: AppTheme.errorColor,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Failed to load',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppTheme.errorColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        canUpload ? Icons.camera_alt : Icons.lock_outlined,
                        size: 32,
                        color: canUpload
                            ? AppTheme.textSecondaryColor
                            : AppTheme.textSecondaryColor.withOpacity(0.5),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        canUpload ? title : 'Upload before image first',
                        style: TextStyle(
                          fontSize: canUpload ? 12 : 10,
                          color: canUpload
                              ? AppTheme.textSecondaryColor
                              : AppTheme.textSecondaryColor.withOpacity(0.5),
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.error_outline,
                size: 64,
                color: AppTheme.errorColor,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Error loading order details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: const TextStyle(color: AppTheme.textSecondaryColor),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Helper Methods
  bool _shouldShowCustomerInfo(Order order) {
    final now = DateTime.now();

    // Hide customer number if order is completed or cancelled
    if (order.status.toLowerCase() == 'completed' || order.status.toLowerCase() == 'cancelled') {
      return false;
    }

    // Hide customer number if event time has passed
    if (_isEventCompleted(order, now)) {
      return false;
    }

    // Hide customer number if setup time has expired (setup completed + 2 hours)
    if (_isSetupTimeExpired(order, now)) {
      return false;
    }

    // Parse setup time to get hours (e.g., "2 hrs" -> 2, "3 hours" -> 3)
    int setupHours = _parseSetupTime(order.setupTime ?? '1 hr');

    // Reveal customer number 2 hours before setup time begins
    // Reveal time = booking date - setup hours - 2 hours
    final revealTime = order.bookingDate.subtract(Duration(hours: setupHours + 2));

    return now.isAfter(revealTime);
  }

  bool _isEventCompleted(Order order, DateTime now) {
    // Check if booking date and time have passed
    if (order.bookingTime != null && order.bookingTime!.isNotEmpty) {
      // Parse booking time and combine with booking date
      try {
        final timeParts = order.bookingTime!.split(':');
        if (timeParts.length >= 2) {
          final hours = int.parse(timeParts[0]);
          final minutes = int.parse(timeParts[1]);
          final eventDateTime = DateTime(
            order.bookingDate.year,
            order.bookingDate.month,
            order.bookingDate.day,
            hours,
            minutes,
          );
          return now.isAfter(eventDateTime);
        }
      } catch (e) {
        // If parsing fails, fall back to just date comparison
      }
    }

    // Fallback: just check if booking date has passed
    return now.isAfter(order.bookingDate);
  }

  bool _isSetupTimeExpired(Order order, DateTime now) {
    // Check if setup time has completed and 2 hours have passed
    final setupHours = _parseSetupTime(order.setupTime ?? '1 hr');
    final setupEndTime = order.bookingDate.add(Duration(hours: setupHours));
    final hideTime = setupEndTime.add(const Duration(hours: 2));

    return now.isAfter(hideTime);
  }

  int _parseSetupTime(String setupTime) {
    // Handle various formats like "2 hrs", "3 hours", "1 hr", etc.
    final RegExp regex = RegExp(r'(\d+)');
    final match = regex.firstMatch(setupTime.toLowerCase());

    if (match != null) {
      return int.tryParse(match.group(1) ?? '1') ?? 1;
    }

    // Default to 1 hour if parsing fails
    return 1;
  }

  String _getContactRevealMessage(Order order) {
    final setupHours = _parseSetupTime(order.setupTime ?? '1 hr');
    final revealHours = setupHours + 2;

    return 'Contact will be revealed $revealHours hours before setup begins';
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return AppTheme.warningColor;
      case 'confirmed':
        return Colors.green;
      case 'on_the_way':
        return AppTheme.accentPurple;
      case 'qr_verified':
        return AppTheme.accentTeal;
      case 'started':
        return AppTheme.warningColor;
      case 'completed':
        return AppTheme.successColor;
      case 'cancelled':
        return AppTheme.errorColor;
      default:
        return AppTheme.textDisabledColor;
    }
  }

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'on_the_way':
        return 'On The Way';
      case 'qr_verified':
        return 'QR Verified';
      case 'started':
        return 'Setup Started';
      default:
        return status[0].toUpperCase() + status.substring(1).toLowerCase();
    }
  }

  // Helper Methods for UI
  Widget _buildInfoItem(String label, String value, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondaryColor,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: color ?? AppTheme.textPrimaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildFlatInfoRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textPrimaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Action Methods
  Future<void> _openInGoogleMaps(Order order) async {
    try {
      bool urlLaunched = false;

      if (order.addressLatitude != null && order.addressLongitude != null) {
        final lat = order.addressLatitude!;
        final lng = order.addressLongitude!;

        // Try multiple URL schemes for better compatibility
        final urls = [
          'https://maps.google.com/?q=$lat,$lng&navigate=yes',
          'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
          'geo:$lat,$lng?q=$lat,$lng(Order Location)',
          'https://maps.google.com/?q=$lat,$lng',
        ];

        for (final urlString in urls) {
          try {
            final uri = Uri.parse(urlString);
            await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
              webOnlyWindowName: '_blank',
            );
            _showSnackBar('Opening Maps...');
            urlLaunched = true;
            break;
          } catch (e) {
            if (kDebugMode) {
              print('Failed to launch $urlString: $e');
            }
            continue;
          }
        }
      } else if (order.venueAddress != null && order.venueAddress!.isNotEmpty) {
        final encodedAddress = Uri.encodeComponent(order.venueAddress!);

        // Try different URL schemes with address
        final urls = [
          'https://maps.google.com/?q=$encodedAddress&navigate=yes',
          'https://www.google.com/maps/dir/?api=1&destination=$encodedAddress',
          'https://maps.google.com/?q=$encodedAddress',
        ];

        for (final urlString in urls) {
          try {
            final uri = Uri.parse(urlString);
            await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
              webOnlyWindowName: '_blank',
            );
            _showSnackBar('Opening Maps...');
            urlLaunched = true;
            break;
          } catch (e) {
            if (kDebugMode) {
              print('Failed to launch $urlString: $e');
            }
            continue;
          }
        }
      } else {
        _showSnackBar('Location not available', isError: true);
        return;
      }

      if (!urlLaunched) {
        _showSnackBar(
            'Unable to open maps. Please check your internet connection or install a maps app.',
            isError: true);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error in _openInGoogleMaps: $e');
      }
      _showSnackBar('Error opening maps. Please try again.', isError: true);
    }
  }

  Future<void> _markAsOnTheWay(Order order) async {
    setState(() {
      _isUpdatingStatus = true;
    });

    try {
      await ref.read(orderServiceProvider).updateOrderStatus(
            orderId: order.id,
            status: 'on_the_way',
          );
      ref.invalidate(ordersProvider);
      _showSnackBar('Status updated to "On The Way"');
    } catch (e) {
      _showSnackBar('Failed to update status: $e', isError: true);
    } finally {
      setState(() {
        _isUpdatingStatus = false;
      });
    }
  }

  Future<void> _scanQRCode(Order order) async {
    // Navigate to QR scanner screen
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderQRScannerScreen(orderId: order.id),
      ),
    );

    if (result == true) {
      // QR verified successfully
      setState(() {
        _isUpdatingStatus = true;
      });

      try {
        await ref.read(orderServiceProvider).updateOrderStatus(
              orderId: order.id,
              status: 'qr_verified',
            );
        ref.invalidate(ordersProvider);
        _showSnackBar('QR Code verified successfully!');
      } catch (e) {
        _showSnackBar('Failed to verify QR code: $e', isError: true);
      } finally {
        setState(() {
          _isUpdatingStatus = false;
        });
      }
    }
  }

  Future<void> _startSetup(Order order) async {
    setState(() {
      _isUpdatingStatus = true;
    });

    try {
      await ref.read(orderServiceProvider).updateOrderStatus(
            orderId: order.id,
            status: 'started',
          );
      ref.invalidate(ordersProvider);
      _showSnackBar('Setup started! Please upload before and after photos.');
    } catch (e) {
      _showSnackBar('Failed to start setup: $e', isError: true);
    } finally {
      setState(() {
        _isUpdatingStatus = false;
      });
    }
  }

  Future<void> _uploadDecorationImage(Order order, bool isBefore) async {
    try {
      // Check workflow constraint for after image
      if (!isBefore && order.beforeDecorationImage == null) {
        _showSnackBar('Please upload the before decoration image first!',
            isError: true);
        return;
      }

      setState(() {
        _isUploadingImage = true;
      });

      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        // Upload to decoration-images bucket and update order
        await ref.read(orderServiceProvider).uploadDecorationImage(
              orderId: order.id,
              imageType: isBefore ? 'before' : 'after',
              imagePath: pickedFile.path,
            );

        // Refresh the orders to get updated decoration images
        ref.invalidate(ordersProvider('All'));

        _showSnackBar(
            '${isBefore ? 'Before' : 'After'} decoration image uploaded successfully!');
      }
    } catch (e) {
      _showSnackBar('Failed to upload decoration image: $e', isError: true);
    } finally {
      setState(() {
        _isUploadingImage = false;
      });
    }
  }

  Future<void> _callCustomer(Order order) async {
    if (order.customerPhone != null && order.customerPhone!.isNotEmpty) {
      final phoneUrl = 'tel:${order.customerPhone}';
      try {
        await launchUrl(Uri.parse(phoneUrl));
      } catch (e) {
        _showSnackBar('Unable to make call. Please check your phone app.', isError: true);
      }
    } else {
      _showSnackBar('Customer phone number not available', isError: true);
    }
  }

  Future<void> _completeOrder(Order order) async {
    setState(() {
      _isUpdatingStatus = true;
    });

    try {
      // Complete order
      await ref.read(orderServiceProvider).updateOrderStatus(
            orderId: order.id,
            status: 'completed',
          );

      ref.invalidate(ordersProvider);

      // Navigate to success screen with order data
      if (mounted) {
        context.go('/order-success/${order.id}',
            extra: order.copyWith(status: 'completed'));
      }
    } catch (e) {
      _showSnackBar('Failed to complete order: $e', isError: true);
      setState(() {
        _isUpdatingStatus = false;
      });
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
          backgroundColor:
              isError ? AppTheme.errorColor : AppTheme.successColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }
}

// Order Values Calculation Provider
final orderValuesProvider =
    FutureProvider.family<Map<String, double>, Order>((ref, order) async {
  final serviceListingService = ref.read(serviceListingServiceProvider);
  final serviceAddonService = ServiceAddonService();

  try {
    // Get service discounted price from service_listings table using offer_price
    double serviceDiscountedPrice = 0.0;

    if (order.serviceListingId != null && order.serviceListingId!.isNotEmpty) {
      // Fetch the specific service listing to get the offer_price
      final serviceListing = await serviceListingService
          .getServiceListingById(order.serviceListingId!);

      serviceDiscountedPrice = serviceListing?.offerPrice ?? order.totalAmount;
    } else {
      // Fallback to total amount if no service listing ID
      serviceDiscountedPrice = order.totalAmount;
    }

    // Get add-ons discounted prices from service_add_ons table
    double addOnsDiscountedPrice = 0.0;

    if (order.addOnsIds.isNotEmpty) {
      final addOns = await serviceAddonService.getAddonsByIds(order.addOnsIds);

      // Calculate total add-ons price using effectivePrice (discount price or original price)
      for (final addon in addOns) {
        addOnsDiscountedPrice += addon.effectivePrice;
      }
    }

    // Total Order Value = Service Discounted Price + AddOns Discounted Price
    double totalOrderValue = serviceDiscountedPrice + addOnsDiscountedPrice;

    // NEW CALCULATION:
    // Apply the specific deduction formula: totalOrderValue * 0.05 + (totalOrderValue * 0.05) * 0.18
    double deduction = totalOrderValue * 0.05 + (totalOrderValue * 0.05) * 0.18;
    double revenue = totalOrderValue - deduction;

    // Your Earnings = Revenue × 60%
    double yourEarnings = revenue * 0.60;

    // Amount to collect from user = Revenue × 40%
    double amountToCollect = revenue * 0.40;

    return {
      'totalOrderValue': totalOrderValue,
      'revenue': revenue,
      'yourEarnings': yourEarnings,
      'amountToCollect': amountToCollect,
      'serviceDiscountedPrice': serviceDiscountedPrice,
      'addOnsDiscountedPrice': addOnsDiscountedPrice,
      'deduction': deduction,
    };
  } catch (e) {
    // Fallback calculation using order.totalAmount with NEW FORMULA
    double totalOrderValue = order.totalAmount;
    double deduction = totalOrderValue * 0.05 + (totalOrderValue * 0.05) * 0.18;
    double revenue = totalOrderValue - deduction;
    double yourEarnings = revenue * 0.60;
    double amountToCollect = revenue * 0.40;

    return {
      'totalOrderValue': totalOrderValue,
      'revenue': revenue,
      'yourEarnings': yourEarnings,
      'amountToCollect': amountToCollect,
      'serviceDiscountedPrice': totalOrderValue,
      'addOnsDiscountedPrice': 0.0,
      'deduction': deduction,
    };
  }
});

// Order QR Scanner Screen
class OrderQRScannerScreen extends StatefulWidget {
  final String orderId;

  const OrderQRScannerScreen({super.key, required this.orderId});

  @override
  State<OrderQRScannerScreen> createState() => _OrderQRScannerScreenState();
}

class _OrderQRScannerScreenState extends State<OrderQRScannerScreen> {
  MobileScannerController controller = MobileScannerController();
  bool isScanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: ListenableBuilder(
              listenable: controller,
              builder: (context, child) {
                return Icon(
                  controller.value.torchState == TorchState.on
                      ? Icons.flash_on
                      : Icons.flash_off,
                );
              },
            ),
            onPressed: () => controller.toggleTorch(),
          ),
          IconButton(
            icon: ListenableBuilder(
              listenable: controller,
              builder: (context, child) {
                return Icon(
                  controller.value.cameraDirection == CameraFacing.front
                      ? Icons.camera_front
                      : Icons.camera_rear,
                );
              },
            ),
            onPressed: () => controller.switchCamera(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: MobileScanner(
              controller: controller,
              onDetect: _onDetect,
            ),
          ),
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.all(16),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Scan customer QR code to verify pickup',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onDetect(BarcodeCapture capture) {
    final List<Barcode> barcodes = capture.barcodes;

    if (!isScanned && barcodes.isNotEmpty) {
      final barcode = barcodes.first;
      if (barcode.rawValue != null) {
        setState(() {
          isScanned = true;
        });

        // Verify QR code matches order
        if (barcode.rawValue == widget.orderId ||
            barcode.rawValue!.contains(widget.orderId)) {
          // QR verified successfully
          Navigator.pop(context, true);
        } else {
          // Invalid QR code
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid QR code for this order'),
              backgroundColor: Colors.red,
            ),
          );

          // Reset for another scan
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) {
              setState(() {
                isScanned = false;
              });
            }
          });
        }
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

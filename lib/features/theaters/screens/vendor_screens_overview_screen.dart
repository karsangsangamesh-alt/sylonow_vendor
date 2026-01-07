import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:heroicons/heroicons.dart';

import '../../../core/theme/app_theme.dart';
import '../../onboarding/providers/vendor_provider.dart';
import '../models/private_theater.dart';
import '../models/theater_screen.dart';
import '../providers/vendor_theaters_provider.dart';
import '../service/theater_management_service.dart';
import 'screen_details_screen.dart';

class VendorScreensOverviewScreen extends ConsumerStatefulWidget {
  const VendorScreensOverviewScreen({super.key});

  @override
  ConsumerState<VendorScreensOverviewScreen> createState() =>
      _VendorScreensOverviewScreenState();
}

class _VendorScreensOverviewScreenState
    extends ConsumerState<VendorScreensOverviewScreen> {
  Map<String, List<TheaterScreen>> _theaterScreens = {};
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAllScreens();
  }

  Future<void> _loadAllScreens() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final vendor = await ref.read(vendorProvider.future);
      if (vendor?.authUserId == null) {
        setState(() {
          _error = 'Vendor information not found';
          _isLoading = false;
        });
        return;
      }

      // Get all theaters for vendor
      final theaters = await ref.read(vendorTheatersProvider.future);
      final service = ref.read(theaterManagementServiceProvider);

      // Load screens for each theater
      Map<String, List<TheaterScreen>> allScreens = {};
      for (final theater in theaters) {
        final screens = await service.getTheaterScreens(theater.id);
        allScreens[theater.id] = screens;
      }

      setState(() {
        _theaterScreens = allScreens;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load screens: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  int get _totalScreenCount {
    return _theaterScreens.values
        .fold(0, (sum, screens) => sum + screens.length);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text(
          'My Screens',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimaryColor,
          ),
        ),
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const HeroIcon(
            HeroIcons.arrowLeft,
            style: HeroIconStyle.outline,
            color: AppTheme.textPrimaryColor,
          ),
          onPressed: () => context.pop(),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // Get the first theater to add a screen to
          final theaters = await ref.read(vendorTheatersProvider.future);
          if (theaters.isNotEmpty) {
            final firstTheater = theaters.first;
            context.push('/add-screen/${firstTheater.id}');
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please add a theater first'),
                backgroundColor: AppTheme.errorColor,
              ),
            );
          }
        },
        backgroundColor: AppTheme.primaryColor,
        child: const HeroIcon(
          HeroIcons.plus,
          style: HeroIconStyle.outline,
          color: Colors.white,
          size: 24,
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : _buildContent(),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const HeroIcon(
              HeroIcons.exclamationTriangle,
              style: HeroIconStyle.outline,
              size: 64,
              color: AppTheme.errorColor,
            ),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: AppTheme.textSecondaryColor,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadAllScreens,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_theaterScreens.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadAllScreens,
        color: AppTheme.primaryColor,
        child: _buildEmptyState(),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAllScreens,
      color: AppTheme.primaryColor,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Summary card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildSummaryCard(),
            ),
          ),
          // Screens list
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final theaterId = _theaterScreens.keys.elementAt(index);
                  final screens = _theaterScreens[theaterId]!;

                  return ref.watch(vendorTheatersProvider).when(
                        data: (theaters) {
                          final theater = theaters.firstWhere(
                            (t) => t.id == theaterId,
                            orElse: () => PrivateTheater(
                              id: theaterId,
                              name: 'Unknown Theater',
                              address: '',
                              city: '',
                              state: '',
                              pinCode: '',
                              description: '',
                              amenities: [],
                              images: [],
                              isActive: true,
                            ),
                          );
                          return _buildTheaterScreensSection(theater, screens);
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      );
                },
                childCount: _theaterScreens.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: SizedBox(
        height: MediaQuery.of(context).size.height - 200,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const HeroIcon(
                  HeroIcons.buildingOffice2,
                  style: HeroIconStyle.outline,
                  size: 64,
                  color: AppTheme.textSecondaryColor,
                ),
                const SizedBox(height: 16),
                const Text(
                  'No Screens Yet',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Add theaters and configure screens to get started',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => context.push('/simple-add-theater'),
                  icon: const HeroIcon(
                    HeroIcons.plus,
                    style: HeroIconStyle.outline,
                    size: 20,
                  ),
                  label: const Text('Add Theater'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor,
            AppTheme.primaryColor.withValues(alpha: 0.8)
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.2),
            offset: const Offset(0, 4),
            blurRadius: 12,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const HeroIcon(
              HeroIcons.squares2x2,
              style: HeroIconStyle.outline,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Screens',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$_totalScreenCount',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'Across ${_theaterScreens.length} ${_theaterScreens.length == 1 ? 'Theater' : 'Theaters'}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTheaterScreensSection(
      PrivateTheater theater, List<TheaterScreen> screens) {
    if (screens.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Theater header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.accentTeal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const HeroIcon(
                    HeroIcons.buildingOffice2,
                    style: HeroIconStyle.outline,
                    color: AppTheme.accentTeal,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        theater.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimaryColor,
                        ),
                      ),
                      Text(
                        '${screens.length} ${screens.length == 1 ? 'Screen' : 'Screens'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    // Navigate to time slot management for the first screen of this theater
                    if (screens.isNotEmpty) {
                      final firstScreen = screens.first;
                      context.push(
                          '/time-slots/${firstScreen.id}?screenName=${Uri.encodeComponent(firstScreen.screenName)}&theaterId=${theater.id}');
                    }
                  },
                  icon: const HeroIcon(
                    HeroIcons.clock,
                    style: HeroIconStyle.outline,
                    size: 20,
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Screens list
          ...screens.map((screen) => _buildScreenItem(screen, theater)),
        ],
      ),
    );
  }

  Widget _buildScreenItem(TheaterScreen screen, PrivateTheater theater) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.shade100,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Screen Image
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey.shade200,
                ),
                clipBehavior: Clip.antiAlias,
                child: screen.images.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: screen.images.first,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.primaryColor,
                            strokeWidth: 2,
                          ),
                        ),
                        errorWidget: (context, url, error) => Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            HeroIcon(
                              HeroIcons.photo,
                              size: 32,
                              color: Colors.grey.shade400,
                            ),
                          ],
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          HeroIcon(
                            HeroIcons.photo,
                            size: 32,
                            color: Colors.grey.shade400,
                          ),
                        ],
                      ),
              ),
              const SizedBox(width: 12),
              // Screen Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: screen.isActive
                                ? AppTheme.successColor.withValues(alpha: 0.1)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '#${screen.screenNumber}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: screen.isActive
                                  ? AppTheme.successColor
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: screen.isActive
                                ? AppTheme.successColor.withValues(alpha: 0.1)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            screen.isActive ? 'Active' : 'Inactive',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: screen.isActive
                                  ? AppTheme.successColor
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      screen.screenName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimaryColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const HeroIcon(
                          HeroIcons.users,
                          size: 14,
                          color: AppTheme.textSecondaryColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Capacity: ${screen.allowedCapacity}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    context.push(
                        '/time-slots/${screen.id}?screenName=${Uri.encodeComponent(screen.screenName)}&theaterId=${theater.id}');
                  },
                  icon: const HeroIcon(
                    HeroIcons.clock,
                    style: HeroIconStyle.outline,
                    size: 16,
                  ),
                  label: const Text('Manage Slots'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ScreenDetailsScreen(
                          screen: screen,
                          theater: theater,
                        ),
                      ),
                    );
                  },
                  icon: const HeroIcon(
                    HeroIcons.eye,
                    style: HeroIconStyle.outline,
                    size: 16,
                  ),
                  label: const Text('View Details'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    side: const BorderSide(color: AppTheme.primaryColor),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

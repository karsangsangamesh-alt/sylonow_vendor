import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sylonow_vendor/core/providers/auth_provider.dart';
import 'package:sylonow_vendor/features/onboarding/providers/vendor_provider.dart';
import 'providers/splash_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  String _version = '';
  late AnimationController _animationController;
  bool _animationCompleted = false;
  bool _minDelayCompleted = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this);
    _initPackageInfo();
    _startMinimumDelay();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _initPackageInfo() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _version = 'v${info.version}';
      });
    }
  }

  void _startMinimumDelay() async {
    // Ensure splash screen shows for at least 2 seconds
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() {
        _minDelayCompleted = true;
      });
    }
  }

  void _onAnimationComplete() {
    if (mounted) {
      setState(() {
        _animationCompleted = true;
      });
      // Notify the router that animation is complete
      if (_minDelayCompleted) {
        ref.read(splashAnimationCompletedProvider.notifier).state = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mark splash animation as complete when both conditions are met
    if (_animationCompleted && _minDelayCompleted) {
      // Use a microtask to avoid setState during build
      Future.microtask(() {
        if (mounted) {
          ref.read(splashAnimationCompletedProvider.notifier).state = true;
        }
      });
    }

    // Always watch auth and vendor states (router will handle when to navigate)
    ref.watch(authStateProvider);
    ref.watch(vendorProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Lottie.asset(
                'assets/animations/splash2.json',
                controller: _animationController,
                width: MediaQuery.of(context).size.width,
                height: MediaQuery.of(context).size.height,
                fit: BoxFit.cover,
                repeat: false,
                onLoaded: (composition) {
                  _animationController.duration = composition.duration;
                  _animationController.forward().then((_) {
                    _onAnimationComplete();
                  });
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 32),
              child: Text(
                _version.isEmpty ? '' : _version,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

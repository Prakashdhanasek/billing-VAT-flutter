import 'dart:developer' as dev;
import 'dart:io';
import 'dart:math';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/services/force_update_service.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/authentication_screens/controller/auth_controller.dart';
import 'package:accounting_flutter/views/authentication_screens/login_screen.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/bottom_navigation_screen.dart';
import 'package:accounting_flutter/views/module_screen/controller/module_controller.dart';
import 'package:accounting_flutter/views/module_screen/ui/module_set_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _ringController;

  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _textSlide;
  late Animation<double> _textOpacity;
  late Animation<double> _taglineOpacity;
  late Animation<double> _ringScale;
  late Animation<double> _ringOpacity;

  @override
  void initState() {
    super.initState();

    // Ring pulse animation
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _ringScale = Tween<double>(begin: 0.0, end: 1.2).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeOutCubic),
    );
    _ringOpacity = Tween<double>(begin: 0.6, end: 0.0).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeOut),
    );

    // Logo animation
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _logoScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    // Text animation
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _textSlide = Tween<double>(begin: 30.0, end: 0.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOutCubic),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeIn),
    );
    _taglineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _textController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeIn),
      ),
    );

    _startAnimations();
  }

  Future<void> _startAnimations() async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    _ringController.forward();
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    _logoController.forward();
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    _textController.forward();

    // Start auth check after animations settle
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    _checkAuthenticationStatus();
  }

  Future<void> _checkAuthenticationStatus() async {
    try {
      if (!mounted) return;

      // Initialize offline mode state from storage
      await OfflineManager.init();

      // Skip force update check when offline or no connectivity
      if (!OfflineManager.isOffline) {
        // Quick connectivity check before making API calls
        bool hasInternet = false;
        try {
          final result = await InternetAddress.lookup('www.google.com')
              .timeout(const Duration(seconds: 3));
          hasInternet = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
        } catch (_) {
          hasInternet = false;
        }

        if (hasInternet) {
          final needsUpdate = await ForceUpdateService.checkForUpdate(context);
          if (needsUpdate) return;
        }
      }

      if (!mounted) return;

      final accessToken = await SecureStorage.getAccessToken();

      if (!mounted) return;

      if (accessToken != null && accessToken.isNotEmpty) {


        if (OfflineManager.isOffline) {
          // Device lock check for offline plan on app restart
          final subscriptionDeviceId = await SecureStorage.getSubscriptionDeviceId();
          final localDeviceId = await SecureStorage.getDeviceId();
          dev.log('Splash device check: local=$localDeviceId, subscription=$subscriptionDeviceId');
          if (subscriptionDeviceId != null &&
              subscriptionDeviceId.isNotEmpty &&
              localDeviceId != subscriptionDeviceId) {
            if (mounted) {
              AuthController.showDeviceBlockedDialog(context);
            }
            return;
          }

          // Offline mode: read user modules from local DB, skip API call
          final localModules =
              await AppDatabase.instance.select(AppDatabase.instance.userModules).get();

          if (!mounted) return;

          if (localModules.isEmpty) {
            Navigator.pushReplacement(
              context,
              _buildPageRoute(const ModuleSetScreen()),
            );
          } else {
            // Store first module name for reference
            await SecureStorage.storeUserModuleName(localModules.first.moduleName);
            Navigator.pushReplacement(
              context,
              _buildPageRoute(const BottomNavigationScreen()),
            );
          }
        } else {
          // Online mode: try API first, fall back to local DB if offline
          bool hasInternet = false;
          try {
            final result = await InternetAddress.lookup('www.google.com')
                .timeout(const Duration(seconds: 3));
            hasInternet = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
          } catch (_) {
            hasInternet = false;
          }

          if (hasInternet) {
            // Online: fetch modules from API
            final moduleController = context.read<ModuleController>();
            final userModules =
                await moduleController.fetchUserModules(context: context);

            if (!mounted) return;

            if (userModules.isEmpty) {
              // API returned empty, try local DB
              final localModules =
                  await AppDatabase.instance.select(AppDatabase.instance.userModules).get();
              if (localModules.isNotEmpty) {
                await SecureStorage.storeUserModuleName(localModules.first.moduleName);
                Navigator.pushReplacement(
                  context,
                  _buildPageRoute(const BottomNavigationScreen()),
                );
              } else {
                Navigator.pushReplacement(
                  context,
                  _buildPageRoute(const ModuleSetScreen()),
                );
              }
            } else {
              Navigator.pushReplacement(
                context,
                _buildPageRoute(const BottomNavigationScreen()),
              );
            }
          } else {
            // No internet: go straight to local DB
            final localModules =
                await AppDatabase.instance.select(AppDatabase.instance.userModules).get();

            if (!mounted) return;

            if (localModules.isNotEmpty) {
              await SecureStorage.storeUserModuleName(localModules.first.moduleName);
              Navigator.pushReplacement(
                context,
                _buildPageRoute(const BottomNavigationScreen()),
              );
            } else {
              Navigator.pushReplacement(
                context,
                _buildPageRoute(const ModuleSetScreen()),
              );
            }
          }
        }
      } else {
        Navigator.pushReplacement(
          context,
          _buildPageRoute(LoginScreen()),
        );
      }
    } catch (e) {
      debugPrint('SplashScreen error: $e');
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        _buildPageRoute(LoginScreen()),
      );
    }
  }

  PageRouteBuilder _buildPageRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
      transitionDuration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _ringController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: AppColors.whiteColor,
        child: Stack(
          children: [
            // Background pattern
            ..._buildBackgroundDots(size),

            // Main content
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Animated logo with ring
                  SizedBox(
                    width: size.width * 0.4,
                    height: size.width * 0.4,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Expanding ring
                        AnimatedBuilder(
                          animation: _ringController,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _ringScale.value,
                              child: Opacity(
                                opacity: _ringOpacity.value,
                                child: Container(
                                  width: size.width * 0.4,
                                  height: size.width * 0.4,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.primaryBlueColor,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                        // Logo image
                        AnimatedBuilder(
                          animation: _logoController,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _logoScale.value,
                              child: Opacity(
                                opacity: _logoOpacity.value,
                                child: Image.asset(
                                  'assets/home_assets/splash_logo.png',
                                  width: size.width * 0.32,
                                  height: size.width * 0.32,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: size.height * 0.04),

                  // App name
                  AnimatedBuilder(
                    animation: _textController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _textSlide.value),
                        child: Opacity(
                          opacity: _textOpacity.value,
                          child: Text(
                            'Interface 360',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryTextColor,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 8),

                  // Tagline
                  AnimatedBuilder(
                    animation: _textController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _taglineOpacity.value,
                        child: Text(
                          'Smart Business Management',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: AppColors.mediumGrey,
                            letterSpacing: 0.8,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Bottom loading indicator
            Positioned(
              bottom: size.height * 0.08,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _textController,
                builder: (context, child) {
                  return Opacity(
                    opacity: _taglineOpacity.value,
                    child: Column(
                      children: [
                        SizedBox(
                          width: size.width * 0.12,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              backgroundColor: Colors.grey.shade200,
                              valueColor:
                                  const AlwaysStoppedAnimation<Color>(AppColors.primaryBlueColor),
                              minHeight: 3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBackgroundDots(Size size) {
    final random = Random(42);
    return List.generate(15, (index) {
      final left = random.nextDouble() * size.width;
      final top = random.nextDouble() * size.height;
      final dotSize = random.nextDouble() * 4 + 2;
      final opacity = random.nextDouble() * 0.15 + 0.05;

      return Positioned(
        left: left,
        top: top,
        child: AnimatedBuilder(
          animation: _logoController,
          builder: (context, child) {
            return Opacity(
              opacity: _logoOpacity.value * opacity,
              child: Container(
                width: dotSize,
                height: dotSize,
                decoration: const BoxDecoration(
                  color: AppColors.primaryBlueColor,
                  shape: BoxShape.circle,
                ),
              ),
            );
          },
        ),
      );
    });
  }
}

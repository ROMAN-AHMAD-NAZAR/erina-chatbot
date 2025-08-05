// /lib/screens/splash_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
  import 'package:untitled/screens/database_connection_screen.dart';
import 'package:untitled/screens/social_login_screen.dart';
import 'package:untitled/helpers/responsive_helper.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  // Check login status and navigate accordingly
  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

    // We use a timer to ensure the splash screen is visible for a moment.
    Timer(const Duration(seconds: 3), () async {
      if (mounted) {
        if (isLoggedIn) {
          // User is already logged in, go directly to database connection screen
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const EnhancedDatabaseConnectPage()),
          );
        } else {
          // User is not logged in, go to social login screen
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const SocialLoginScreen()),
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    
    // Responsive dimensions
    final logoSize = isMobile ? 70.0 : isTablet ? 80.0 : 90.0;
    final decorativeSize1 = isMobile ? 150.0 : isTablet ? 200.0 : 250.0;
    final decorativeSize2 = isMobile ? 200.0 : isTablet ? 250.0 : 300.0;
    final fontSize = isMobile ? 24.0 : isTablet ? 28.0 : 32.0;
    final subtitleSize = isMobile ? 14.0 : isTablet ? 16.0 : 18.0;
    
    return Scaffold(
      backgroundColor: const Color(0xFF38B449),
      body: SafeArea(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // --- Responsive Decorative Background Elements ---

            // Top-left semi-transparent square
            Positioned(
              top: -decorativeSize1 * 0.25,
              left: -decorativeSize1 * 0.25,
              child: Container(
                width: decorativeSize1,
                height: decorativeSize1,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(decorativeSize1 * 0.2),
                ),
              ),
            ),

            // Bottom-right semi-transparent square
            Positioned(
              bottom: -decorativeSize2 * 0.2,
              right: -decorativeSize2 * 0.2,
              child: Container(
                width: decorativeSize2,
                height: decorativeSize2,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(decorativeSize2 * 0.2),
                ),
              ),
            ),

          // --- Responsive Centered Logo and Loading Indicator ---
          Padding(
            padding: ResponsiveHelper.getResponsivePadding(context),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Responsive app logo
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: logoSize / 2,
                      backgroundColor: Colors.black,
                      child: Text(
                        'E',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: logoSize * 0.55,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(width: ResponsiveHelper.getResponsiveSpacing(context)),
                    Text(
                      "RINA",
                      style: TextStyle(
                        fontSize: logoSize * 0.55,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context)),
                Text(
                  'AI Assistant',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: subtitleSize,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context, mobile: 40, tablet: 50, desktop: 60)),

                // Responsive loading indicator
                SizedBox(
                  width: ResponsiveHelper.getResponsiveIconSize(context, mobile: 24, tablet: 28, desktop: 32),
                  height: ResponsiveHelper.getResponsiveIconSize(context, mobile: 24, tablet: 28, desktop: 32),
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white.withOpacity(0.8)),
                    strokeWidth: ResponsiveHelper.isMobile(context) ? 2.5 : 3.0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ));
  }
}
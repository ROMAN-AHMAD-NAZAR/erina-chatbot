// /lib/screens/social_login_screen.dart
import 'package:untitled/screens/database_connection_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // For kIsWeb
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:untitled/screens/email_login_screen.dart';
import 'package:untitled/screens/database_connection_screen.dart';
import 'package:untitled/screens/signup_screen.dart';
import 'package:untitled/theme/app_theme.dart';
import 'package:flutter/services.dart'; // For PlatformException
import 'package:untitled/helpers/responsive_helper.dart';

class SocialLoginScreen extends StatelessWidget {
  const SocialLoginScreen({super.key});

  // --- ENHANCED GOOGLE SIGN-IN LOGIC ---
  Future<void> _signInWithGoogle(BuildContext context) async {
    // Check if context is still valid before showing dialog
    if (!context.mounted) return;

    // Test Firebase configuration
    try {
      debugPrint('🔍 Testing Firebase configuration...');
      final currentUser = FirebaseAuth.instance.currentUser;
      debugPrint('📱 Current Firebase user: ${currentUser?.email ?? 'None'}');
    } catch (e) {
      debugPrint('❌ Firebase configuration error: $e');
    }

    // Show a loading indicator for better user experience
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
        ),
      ),
    );

    try {
      UserCredential? userCredential;

      if (kIsWeb) {
        // Web-specific Google Sign-In
        GoogleAuthProvider googleProvider = GoogleAuthProvider();

        // Add scopes if needed
        googleProvider.addScope('https://www.googleapis.com/auth/contacts.readonly');
        googleProvider.addScope('email');
        googleProvider.addScope('profile');

        // Set custom parameters if needed
        googleProvider.setCustomParameters({
          'login_hint': 'user@example.com'
        });

        userCredential = await FirebaseAuth.instance.signInWithPopup(googleProvider);
      } else {
        // Mobile-specific Google Sign-In
        debugPrint('🔐 Starting Google Sign-In for mobile...');
        
        // Check if Google Play Services are available
        try {
          final GoogleSignIn googleSignIn = GoogleSignIn(
            scopes: [
              'email',
              'https://www.googleapis.com/auth/contacts.readonly',
            ],
          );

          // Test if Google Sign-In is available
          debugPrint('🔍 Testing Google Sign-In availability...');
          final isSignedIn = await googleSignIn.isSignedIn();
          debugPrint('📱 Current sign-in status: $isSignedIn');

          try {
            debugPrint('📱 Calling GoogleSignIn.signIn()...');
            final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

            if (googleUser == null) {
              debugPrint('❌ User cancelled Google Sign-In');
              // The user canceled the sign-in
              if (context.mounted) {
                Navigator.pop(context); // Dismiss the loading indicator
              }
              return;
            }

            debugPrint('✅ Google Sign-In successful for user: ${googleUser.email}');

            // Enhanced null safety checks for Google user data
            final String? userEmail = googleUser.email;
            final String? userDisplayName = googleUser.displayName;
            
            if (userEmail == null || userEmail.isEmpty) {
              debugPrint('❌ User email is null or empty');
              if (context.mounted) {
                Navigator.pop(context);
                _showErrorSnackBar(context, 'Failed to get user email from Google. Please try again.');
              }
              return;
            }

            if (userDisplayName == null || userDisplayName.isEmpty) {
              debugPrint('❌ User display name is null or empty');
              if (context.mounted) {
                Navigator.pop(context);
                _showErrorSnackBar(context, 'Failed to get user display name from Google. Please try again.');
              }
              return;
            }

            debugPrint('🔑 Getting Google authentication tokens...');
            final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

            // Enhanced null safety checks for authentication tokens
            final String? accessToken = googleAuth.accessToken;
            final String? idToken = googleAuth.idToken;
            
            if (accessToken == null || accessToken.isEmpty) {
              debugPrint('❌ Access token is null or empty');
              if (context.mounted) {
                Navigator.pop(context);
                _showErrorSnackBar(context, 'Failed to get access token from Google. Please try again.');
              }
              return;
            }

            if (idToken == null || idToken.isEmpty) {
              debugPrint('❌ ID token is null or empty');
              if (context.mounted) {
                Navigator.pop(context);
                _showErrorSnackBar(context, 'Failed to get ID token from Google. Please try again.');
              }
              return;
            }

            debugPrint('✅ Got authentication tokens successfully');

            final OAuthCredential credential = GoogleAuthProvider.credential(
              accessToken: accessToken,
              idToken: idToken,
            );

            debugPrint('🔥 Signing in to Firebase with Google credential...');
            // Sign in to Firebase with the Google user credential
            userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
            debugPrint('✅ Firebase authentication successful');
          } catch (googleError) {
            debugPrint('🔥 Google Sign-In specific error: $googleError');
            debugPrint('🔥 Error type: ${googleError.runtimeType}');
            
            if (googleError is PlatformException) {
              debugPrint('🔥 PlatformException code: ${googleError.code}');
              debugPrint('🔥 PlatformException message: ${googleError.message}');
              debugPrint('🔥 PlatformException details: ${googleError.details}');
              
              // Handle specific error codes
              switch (googleError.code) {
                case 'sign_in_failed':
                  if (context.mounted) {
                    Navigator.pop(context);
                    _showErrorSnackBar(context, 'Google Sign-In failed. Please check your internet connection and try again.');
                  }
                  return;
                case 'network_error':
                  if (context.mounted) {
                    Navigator.pop(context);
                    _showErrorSnackBar(context, 'Network error. Please check your internet connection and try again.');
                  }
                  return;
                case 'sign_in_canceled':
                  if (context.mounted) {
                    Navigator.pop(context);
                    // User cancelled, just dismiss the dialog
                    Navigator.pop(context);
                  }
                  return;
                default:
                  if (context.mounted) {
                    Navigator.pop(context);
                    _showErrorSnackBar(context, 'Google Sign-In failed: ${googleError.message ?? 'Unknown error'}. Please try again.');
                  }
                  return;
              }
            }
            
            if (context.mounted) {
              Navigator.pop(context);
              _showErrorSnackBar(context, 'Google Sign-In failed. Please check your internet connection and try again.');
            }
            return;
          }
        } catch (e) {
          debugPrint('❌ Google Sign-In setup error: $e');
          if (context.mounted) {
            Navigator.pop(context);
            _showErrorSnackBar(context, 'Google Sign-In is not available. Please try again.');
          }
          return;
        }
      }

      // Enhanced null safety check for user credential
      if (userCredential?.user != null && context.mounted) {
        debugPrint('✅ User credential obtained successfully');
        // Dismiss loading dialog
        Navigator.pop(context);

        // Save login status with enhanced error handling
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('isLoggedIn', true);
          debugPrint('✅ Login status saved to preferences');
        } catch (e) {
          debugPrint('❌ Error saving login status: $e');
          // Continue with navigation even if saving fails
        }

        // Navigate to the database connection screen, clearing the login screens from the stack
        try {
          debugPrint('🔄 Navigating to database connection screen...');
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const EnhancedDatabaseConnectPage()),
                (Route<dynamic> route) => false,
          );
          debugPrint('✅ Navigation successful');
        } catch (navigationError) {
          debugPrint('❌ Navigation error: $navigationError');
          _showErrorSnackBar(context, 'Navigation failed. Please try again.');
        }
      } else if (context.mounted) {
        debugPrint('❌ User credential is null');
        Navigator.pop(context);
        _showErrorSnackBar(context, 'Sign-in failed. Please try again.');
      }

    } on FirebaseAuthException catch (e) {
      debugPrint('🔥 FirebaseAuthException: ${e.code} - ${e.message}');
      if (context.mounted) {
        Navigator.pop(context);
        String errorMessage = _getFirebaseAuthErrorMessage(e.code);
        _showErrorSnackBar(context, errorMessage);
      }
    } catch (e) {
      debugPrint('🔥 General exception: $e');
      debugPrint('🔥 Error type: ${e.runtimeType}');
      // If an error occurs, dismiss the loading indicator and show an error message
      if (context.mounted) {
        Navigator.pop(context);
        _showErrorSnackBar(context, 'Failed to sign in with Google. Please try again.');
      }

      // Log error for debugging (remove in production)
      debugPrint('Google Sign-In Error: $e');
      debugPrint('Error type: ${e.runtimeType}');
      if (e is Exception) {
        debugPrint('Exception details: ${e.toString()}');
      }
    }
  }

  // Helper method to get user-friendly error messages
  String _getFirebaseAuthErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'account-exists-with-different-credential':
        return 'An account already exists with a different sign-in method.';
      case 'invalid-credential':
        return 'The credential is invalid or has expired.';
      case 'operation-not-allowed':
        return 'Google sign-in is not enabled. Please contact support.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Invalid password.';
      case 'invalid-verification-code':
        return 'Invalid verification code.';
      case 'invalid-verification-id':
        return 'Invalid verification ID.';
      case 'popup-closed-by-user':
        return 'Sign-in popup was closed before completion.';
      case 'popup-blocked':
        return 'Sign-in popup was blocked by the browser.';
      default:
        return 'An error occurred during sign-in. Please try again.';
    }
  }

  // Helper method to show error messages
  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    
    // Responsive dimensions
    final logoSize = isMobile ? 20.0 : isTablet ? 25.0 : 30.0;
    final fontSize = isMobile ? 24.0 : isTablet ? 28.0 : 32.0;
    final maxWidth = isMobile ? 350.0 : isTablet ? 400.0 : 450.0;
    
    return Scaffold(
      backgroundColor: AppTheme.lightGrey,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: ResponsiveHelper.getResponsivePadding(context),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Container(
                padding: ResponsiveHelper.getResponsivePadding(context, 
                  mobile: const EdgeInsets.all(24.0),
                  tablet: const EdgeInsets.all(28.0),
                  desktop: const EdgeInsets.all(32.0),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: ResponsiveHelper.getResponsiveBorderRadius(context, mobile: 16, tablet: 18, desktop: 20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      spreadRadius: 5,
                      blurRadius: 15,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // --- Responsive Logo and Text ---
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: logoSize,
                          backgroundColor: Colors.black,
                          child: Text(
                            'E',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: logoSize * 1.3,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        SizedBox(width: ResponsiveHelper.getResponsiveSpacing(context)),
                        Text(
                          "RINA",
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context, mobile: 20, tablet: 24, desktop: 28)),

                  // --- Responsive Social Login Buttons ---
                  _buildSocialButton(
                    context: context,
                    icon: FontAwesomeIcons.google,
                    text: 'Continue with Google',
                    onPressed: () => _signInWithGoogle(context),
                    color: Colors.red.shade600,
                  ),
                  SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context)),
                  _buildSocialButton(
                    context: context,
                    icon: FontAwesomeIcons.apple,
                    text: 'Continue with Apple',
                    onPressed: () {
                      _showComingSoonDialog(context, 'Apple Sign-In');
                    },
                    color: Colors.black,
                  ),
                  SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context)),
                  _buildSocialButton(
                    context: context,
                    icon: FontAwesomeIcons.facebook,
                    text: 'Continue with Facebook',
                    onPressed: () {
                      _showComingSoonDialog(context, 'Facebook Sign-In');
                    },
                    color: Colors.blue.shade700,
                  ),
                  SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context)),
                  _buildSocialButton(
                    context: context,
                    icon: FontAwesomeIcons.twitter,
                    text: 'Continue with Twitter',
                    onPressed: () {
                      _showComingSoonDialog(context, 'Twitter Sign-In');
                    },
                    color: Colors.blue.shade400,
                  ),
                  SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context, mobile: 20, tablet: 24, desktop: 28)),

                  // --- Responsive Sign In With Password Button ---
                  ResponsiveHelper.getResponsiveButton(
                    context: context,
                    text: 'Sign in with Password',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const EmailLoginScreen()),
                      );
                    },
                    backgroundColor: Colors.green,
                    textColor: Colors.white,
                  ),
                  SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context, mobile: 20, tablet: 24, desktop: 28)),

                  // --- Responsive Sign Up Link ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Don't have an account?",
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: ResponsiveHelper.getResponsiveFontSize(context, mobile: 12, tablet: 14, desktop: 16),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const SignupScreen()),
                          );
                        },
                        child: Text(
                          'Sign up',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: ResponsiveHelper.getResponsiveFontSize(context, mobile: 12, tablet: 14, desktop: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ));
  }

  // Helper method to show coming soon dialog
  void _showComingSoonDialog(BuildContext context, String feature) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(feature),
        content: Text('$feature coming soon!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Responsive helper widget to build the social buttons consistently
  Widget _buildSocialButton({
    required BuildContext context,
    required IconData icon,
    required String text,
    required VoidCallback onPressed,
    Color? color,
  }) {
    return OutlinedButton.icon(
      icon: Icon(
        icon,
        size: ResponsiveHelper.getResponsiveIconSize(context, mobile: 16, tablet: 18, desktop: 20),
        color: color ?? Colors.black87,
      ),
      label: Text(
        text,
        style: TextStyle(
          color: Colors.black87,
          fontWeight: FontWeight.w500,
          fontSize: ResponsiveHelper.getResponsiveFontSize(context, mobile: 12, tablet: 14, desktop: 16),
        ),
      ),
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.black87,
        minimumSize: Size(double.infinity, ResponsiveHelper.getResponsiveButtonHeight(context)),
        shape: RoundedRectangleBorder(
          borderRadius: ResponsiveHelper.getResponsiveBorderRadius(context),
        ),
        side: BorderSide(color: Colors.grey.shade300),
        elevation: 0,
      ).copyWith(
        overlayColor: MaterialStateProperty.all(Colors.grey.shade50),
      ),
    );
  }
}
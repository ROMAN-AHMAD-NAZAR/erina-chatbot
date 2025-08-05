// /lib/screens/otp_verification_screen.dart

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pinput/pinput.dart';
import 'package:untitled/screens/create_new_password_screen.dart';
import 'package:untitled/screens/email_login_screen.dart';

// This enum tells the screen why it was opened
enum VerificationPurpose { signup, passwordReset }

class OtpVerificationScreen extends StatefulWidget {
  final String email;
  final String? password; // Only for signup
  final String otp;
  final VerificationPurpose purpose;

  const OtpVerificationScreen({
    super.key,
    required this.email,
    required this.otp,
    required this.purpose,
    this.password,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _pinController = TextEditingController();
  bool _isLoading = false;
  late Timer _timer;
  int _countdown = 60; // Timer for resend
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    startTimer();
  }

  @override
  void dispose() {
    _timer.cancel();
    _pinController.dispose();
    super.dispose();
  }

  void startTimer() {
    setState(() {
      _canResend = false;
      _countdown = 60;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 0) {
        setState(() => _countdown--);
      } else {
        setState(() => _canResend = true);
        timer.cancel();
      }
    });
  }

  void _resendCode() {
    // We simulate sending a new code
    final newOtp = 100000 + Random().nextInt(900000);
    print('--- ERINA NEW OTP for ${widget.email} is: $newOtp ---');
    // In a real app, you would also update the widget.otp with the new one
    startTimer();
  }

  String _maskEmail() {
    final atIndex = widget.email.lastIndexOf('@');
    return (atIndex < 4) ? widget.email : '${widget.email.substring(0, 3)}****${widget.email.substring(atIndex)}';
  }

  Future<void> _handleVerification(String pin) async {
    setState(() => _isLoading = true);
    if (pin == widget.otp) {
      if (widget.purpose == VerificationPurpose.signup) {
        await _createUser();
      } else {
        _navigateToCreateNewPassword();
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: Colors.redAccent, content: Text('Invalid OTP. Please try again.')),
      );
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _createUser() async {
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(email: widget.email, password: widget.password!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(backgroundColor: Colors.green, content: Text('Signup Successful! Please log in.')));
        Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const EmailLoginScreen()), (route) => false);
      }
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Colors.redAccent, content: Text('Error: ${e.message}')));
    }
  }

  void _navigateToCreateNewPassword() {
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (context) => CreateNewPasswordScreen(email: widget.email)));
  }

  @override
  Widget build(BuildContext context) {
    final defaultPinTheme = PinTheme(
      width: 60,
      height: 60,
      textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(elevation: 0, backgroundColor: Colors.white, leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text.rich(
              TextSpan(text: 'OTP code verification ', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  children: [TextSpan(text: '🔐', style: TextStyle(fontSize: 24))]),
            ),
            const SizedBox(height: 16),
            Text('We have sent an OTP code to your email and\n${_maskEmail()}. Enter the OTP code below to verify.',
                style: TextStyle(fontSize: 16, color: Colors.grey[600], height: 1.5)),
            const SizedBox(height: 40),
            Center(
              child: Pinput(
                length: 6, // We'll use a 6-digit OTP
                controller: _pinController,
                onCompleted: (pin) => _handleVerification(pin),
                defaultPinTheme: defaultPinTheme,
                focusedPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    border: Border.all(color: Colors.green, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
            Center(
              child: Column(
                children: [
                  const Text("Didn't receive email?", style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  _canResend
                      ? TextButton(onPressed: _resendCode, child: const Text('Resend Code', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)))
                      : Text('You can resend code in $_countdown s', style: const TextStyle(color: Colors.green)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// lib/widgets/success_dialog.dart
import 'package:flutter/material.dart';
import 'package:untitled/theme/app_theme.dart'; // REQUIRED IMPORT

class SuccessDialog extends StatelessWidget {
  const SuccessDialog({super.key});
  // ... (the rest of the code is unchanged and correct)
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      child: Container(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppTheme.primaryColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person_outline, color: Colors.white, size: 48),
            ),
            const SizedBox(height: 24),
            const Text('Log in Successful!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
            const SizedBox(height: 8),
            Text('Please wait...\nYou will be directed to the homepage.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600], fontSize: 14)),
            const SizedBox(height: 24),
            const CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor)),
          ],
        ),
      ),
    );
  }
}
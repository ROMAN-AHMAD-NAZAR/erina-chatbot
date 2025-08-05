import 'package:flutter/material.dart';

class ResponsiveHelper {
  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 600;

  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= 600 && MediaQuery.of(context).size.width < 1200;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= 1200;

  static bool isSmallMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 400;

  static bool isLargeMobile(BuildContext context) =>
      MediaQuery.of(context).size.width >= 400 && MediaQuery.of(context).size.width < 600;

  static double getScreenWidth(BuildContext context) =>
      MediaQuery.of(context).size.width;

  static double getScreenHeight(BuildContext context) =>
      MediaQuery.of(context).size.height;

  static double getResponsiveFontSize(BuildContext context, {
    double mobile = 14,
    double tablet = 16,
    double desktop = 18,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static double getResponsiveIconSize(BuildContext context, {
    double mobile = 20,
    double tablet = 24,
    double desktop = 28,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static double getResponsivePaddingValue(BuildContext context, {
    double mobile = 16,
    double tablet = 20,
    double desktop = 24,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static double getResponsiveSpacing(BuildContext context, {
    double mobile = 8,
    double tablet = 12,
    double desktop = 16,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static EdgeInsets getResponsiveMargin(BuildContext context, {
    EdgeInsets? mobile,
    EdgeInsets? tablet,
    EdgeInsets? desktop,
  }) {
    if (isMobile(context)) {
      return mobile ?? const EdgeInsets.all(16);
    }
    if (isTablet(context)) {
      return tablet ?? const EdgeInsets.all(20);
    }
    return desktop ?? const EdgeInsets.all(24);
  }

  static EdgeInsets getResponsivePadding(BuildContext context, {
    EdgeInsets? mobile,
    EdgeInsets? tablet,
    EdgeInsets? desktop,
  }) {
    if (isMobile(context)) {
      return mobile ?? const EdgeInsets.all(16);
    }
    if (isTablet(context)) {
      return tablet ?? const EdgeInsets.all(20);
    }
    return desktop ?? const EdgeInsets.all(24);
  }

  static double getResponsiveCardHeight(BuildContext context, {
    double mobile = 120,
    double tablet = 140,
    double desktop = 160,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static int getResponsiveGridCrossAxisCount(BuildContext context) {
    if (isMobile(context)) return 1;
    if (isTablet(context)) return 2;
    return 3;
  }

  static double getResponsiveButtonHeight(BuildContext context, {
    double mobile = 48,
    double tablet = 52,
    double desktop = 56,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static double getResponsiveInputHeight(BuildContext context, {
    double mobile = 48,
    double tablet = 52,
    double desktop = 56,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  // --- Chart-specific responsive methods ---
  static double getResponsiveChartHeight(BuildContext context, {
    double mobile = 280,
    double tablet = 320,
    double desktop = 400,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static double getResponsiveChartBarWidth(BuildContext context, {
    double mobile = 20,
    double tablet = 28,
    double desktop = 36,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static double getResponsiveChartLineWidth(BuildContext context, {
    double mobile = 3,
    double tablet = 4,
    double desktop = 5,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static double getResponsiveChartDotRadius(BuildContext context, {
    double mobile = 3,
    double tablet = 4,
    double desktop = 5,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static double getResponsiveChartFontSize(BuildContext context, {
    double mobile = 10,
    double tablet = 11,
    double desktop = 12,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static double getResponsiveChartReservedSize(BuildContext context, {
    double mobile = 35,
    double tablet = 40,
    double desktop = 45,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet;
    return desktop;
  }

  static BorderRadius getResponsiveBorderRadius(BuildContext context, {
    double mobile = 8,
    double tablet = 12,
    double desktop = 16,
  }) {
    double radius = mobile;
    if (isTablet(context)) radius = tablet;
    if (isDesktop(context)) radius = desktop;
    return BorderRadius.circular(radius);
  }

  static Widget getResponsiveLayout({
    required BuildContext context,
    required Widget mobile,
    Widget? tablet,
    Widget? desktop,
  }) {
    if (isDesktop(context) && desktop != null) {
      return desktop;
    }
    if (isTablet(context) && tablet != null) {
      return tablet;
    }
    return mobile;
  }

  static Widget getResponsiveContainer({
    required BuildContext context,
    required Widget child,
    EdgeInsets? margin,
    EdgeInsets? padding,
    BoxDecoration? decoration,
    double? width,
    double? height,
  }) {
    return Container(
      width: width,
      height: height,
      margin: margin ?? getResponsiveMargin(context),
      padding: padding ?? getResponsivePadding(context),
      decoration: decoration,
      child: child,
    );
  }

  static Widget getResponsiveButton({
    required BuildContext context,
    required String text,
    required VoidCallback onPressed,
    Color? backgroundColor,
    Color? textColor,
    IconData? icon,
    bool isLoading = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: getResponsiveButtonHeight(context),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? Colors.green,
          foregroundColor: textColor ?? Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: getResponsiveBorderRadius(context),
          ),
          elevation: 2,
        ),
        child: isLoading
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(textColor ?? Colors.white),
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: getResponsiveIconSize(context)),
                    SizedBox(width: getResponsiveSpacing(context)),
                  ],
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: getResponsiveFontSize(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  static Widget getResponsiveInputField({
    required BuildContext context,
    required String label,
    required TextEditingController controller,
    TextInputType? keyboardType,
    bool obscureText = false,
    String? Function(String?)? validator,
    Widget? suffixIcon,
    String? hintText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: getResponsiveFontSize(context, mobile: 14, tablet: 16, desktop: 16),
            fontWeight: FontWeight.w500,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: getResponsiveSpacing(context, mobile: 6, tablet: 8, desktop: 8)),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          decoration: InputDecoration(
            hintText: hintText,
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: Colors.grey[100],
            contentPadding: EdgeInsets.symmetric(
              horizontal: getResponsivePaddingValue(context, mobile: 12, tablet: 16, desktop: 16),
              vertical: getResponsiveInputHeight(context) / 3,
            ),
            border: OutlineInputBorder(
              borderRadius: getResponsiveBorderRadius(context),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: getResponsiveBorderRadius(context),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: getResponsiveBorderRadius(context),
              borderSide: const BorderSide(color: Colors.green, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: getResponsiveBorderRadius(context),
              borderSide: const BorderSide(color: Colors.red, width: 1),
            ),
          ),
        ),
      ],
    );
  }
} 
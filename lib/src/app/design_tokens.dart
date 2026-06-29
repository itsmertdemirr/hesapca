import 'package:flutter/material.dart';

class AppSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

class AppRadii {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
}

class AppSizing {
  static const touchTarget = 48.0;
  static const cardPadding = 16.0;
  static const inputHeight = 56.0;
  static const icon = 22.0;
  static const dialogMaxWidth = 420.0;
  static const contentMaxWidth = 920.0;
}

class AppTextStyles {
  static TextStyle? cardTitle(BuildContext context) => Theme.of(context)
      .textTheme
      .labelLarge
      ?.copyWith(color: Colors.white70, fontWeight: FontWeight.w700);

  static TextStyle? financialValue(BuildContext context, double size) =>
      Theme.of(context).textTheme.titleLarge?.copyWith(
        fontSize: size,
        fontWeight: FontWeight.w900,
        height: 1.05,
      );
}

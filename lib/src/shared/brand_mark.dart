import 'package:hesapca/src/app/app_config.dart';
import 'package:flutter/material.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Semantics(
        label: '${AppConfig.appName} logosu',
        image: true,
        child: Image.asset(
          'assets/branding/app_icon.png',
          width: 76,
          height: 76,
          filterQuality: FilterQuality.high,
        ),
      );
    }

    return Semantics(
      label: '${AppConfig.appName}. ${AppConfig.tagline}',
      image: true,
      child: Image.asset(
        'assets/branding/logo_horizontal.png',
        width: 290,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }
}

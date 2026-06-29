import 'package:hesapca/src/app/app_config.dart';
import 'package:hesapca/src/app/app_router.dart';
import 'package:hesapca/src/app/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HesapcaApp extends ConsumerWidget {
  const HesapcaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}

import 'dart:async';

import 'package:hesapca/src/app/app_router.dart';
import 'package:hesapca/src/data/providers.dart';
import 'package:hesapca/src/shared/brand_mark.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class GateScreen extends ConsumerStatefulWidget {
  const GateScreen({super.key});

  @override
  ConsumerState<GateScreen> createState() => _GateScreenState();
}

class _GateScreenState extends ConsumerState<GateScreen> {
  bool _booting = false;
  String _status = 'Uygulama hazırlanıyor…';
  Object? _error;
  StackTrace? _stackTrace;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  Future<void> _boot() async {
    if (_booting) return;

    setState(() {
      _booting = true;
      _error = null;
      _stackTrace = null;
      _status = 'Yerel veritabanı hazırlanıyor…';
    });

    try {
      await ref
          .read(accountingRepositoryProvider)
          .ensureSeedData()
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () => throw TimeoutException(
              'SQLite veritabanı 20 saniye içinde açılamadı.',
            ),
          );

      if (!mounted) return;
      setState(() => _status = 'Güvenlik ayarları kontrol ediliyor…');

      final auth = ref.read(authServiceProvider);
      final onboarded = await auth.isOnboarded();
      if (!mounted) return;

      if (!onboarded) {
        context.go('/onboarding');
        return;
      }

      final hasPin = await auth.hasPin();
      if (!mounted) return;

      if (hasPin) {
        final unlocked = await auth.tryBiometric();
        if (!mounted) return;
        context.go(unlocked ? '/app/dashboard' : '/unlock');
      } else {
        context.go('/app/dashboard');
      }
    } catch (error, stackTrace) {
      debugPrint('[BOOT ERROR] $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _error = error;
        _stackTrace = stackTrace;
      });
    } finally {
      if (mounted) {
        setState(() => _booting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.storage_rounded,
                      color: Colors.orangeAccent,
                      size: 64,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Uygulama başlatılamadı',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Yerel veritabanı veya başlangıç servislerinden biri açılamadı. Tekrar deneyin; sorun sürerse teknik ayrıntıları geliştiriciyle paylaşın.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: SelectableText(
                          kDebugMode
                              ? error.toString()
                              : 'Başlangıç servislerinden biri açılamadı.',
                          style: const TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    ),
                    if (kDebugMode && _stackTrace != null) ...[
                      const SizedBox(height: 12),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: const Text('Teknik ayrıntılar'),
                        children: [
                          SelectableText(
                            _stackTrace.toString(),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _booting ? null : _boot,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Tekrar dene'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandMark(compact: true),
              const SizedBox(height: 22),
              const CircularProgressIndicator(),
              const SizedBox(height: 18),
              Text(_status),
            ],
          ),
        ),
      ),
    );
  }
}

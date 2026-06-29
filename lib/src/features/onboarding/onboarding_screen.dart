import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hesapca/src/app/app_router.dart';
import 'package:hesapca/src/app/app_theme.dart';
import 'package:hesapca/src/app/design_tokens.dart';
import 'package:hesapca/src/shared/forms.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pinFormKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  final _repeatPinController = TextEditingController();
  final _pageController = PageController();

  var _page = 0;
  var _saving = false;
  var _hidePin = true;
  var _hideRepeatPin = true;
  String? _submitError;

  @override
  void dispose() {
    _pinController.dispose();
    _repeatPinController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_saving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _submitError = null);

    if (!(_pinFormKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    try {
      final auth = ref.read(authServiceProvider);
      final pin = _pinController.text.trim();
      if (pin.isNotEmpty) {
        await auth.setPin(pin);
        await auth.setBiometricEnabled(await auth.canUseBiometric());
      } else {
        await auth.setBiometricEnabled(false);
      }
      await auth.completeOnboarding();
      if (mounted) context.go('/app/dashboard');
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitError = 'Kurulum tamamlanamadı: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const _OnboardingPage(
        icon: Icons.auto_graph_rounded,
        title: 'İşletmenin nabzı tek panelde',
        body: 'Gelir, gider, alacak, borç ve stok sağlığını anlık izle.',
      ),
      const _OnboardingPage(
        icon: Icons.receipt_long_rounded,
        title: 'Fatura ve cari takip hazır',
        body: 'Satış, alış, tahsilat ve ödemeleri çevrimdışı veritabanıyla sakla.',
      ),
      LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - AppSpacing.lg * 2)
                  .clamp(0, double.infinity).toDouble(),
            ),
            child: Form(
              key: _pinFormKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_rounded, color: AppTheme.blue, size: 58),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'PIN ile koruma',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Text(
                    'İstersen şimdi 4-6 haneli PIN oluştur. Boş bırakırsan doğrudan panele geçersin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AutofillGroup(
                    child: Column(
                      children: [
                        AppTextFormField(
                          controller: _pinController,
                          label: 'Yeni PIN',
                          helperText: 'İsteğe bağlı, 4-6 rakam',
                          keyboardType: TextInputType.number,
                          inputFormatters: pinFormatters,
                          textInputAction: TextInputAction.next,
                          obscureText: _hidePin,
                          maxLength: 6,
                          prefixIcon: const Icon(Icons.pin_rounded),
                          suffixIcon: IconButton(
                            tooltip: _hidePin ? 'PIN’i göster' : 'PIN’i gizle',
                            onPressed: () => setState(() => _hidePin = !_hidePin),
                            icon: Icon(
                              _hidePin
                                  ? Icons.visibility_rounded
                                  : Icons.visibility_off_rounded,
                            ),
                          ),
                          onChanged: (_) {
                            if (_submitError != null) {
                              setState(() => _submitError = null);
                            }
                            _pinFormKey.currentState?.validate();
                          },
                          validator: (value) {
                            final pin = value?.trim() ?? '';
                            final repeat = _repeatPinController.text.trim();
                            if (pin.isEmpty && repeat.isEmpty) return null;
                            if (pin.length < 4) {
                              return 'PIN en az 4 rakam olmalı.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextFormField(
                          controller: _repeatPinController,
                          label: 'PIN tekrar',
                          keyboardType: TextInputType.number,
                          inputFormatters: pinFormatters,
                          textInputAction: TextInputAction.done,
                          obscureText: _hideRepeatPin,
                          maxLength: 6,
                          prefixIcon: const Icon(Icons.check_circle_rounded),
                          suffixIcon: IconButton(
                            tooltip: _hideRepeatPin
                                ? 'PIN tekrarını göster'
                                : 'PIN tekrarını gizle',
                            onPressed: () => setState(
                              () => _hideRepeatPin = !_hideRepeatPin,
                            ),
                            icon: Icon(
                              _hideRepeatPin
                                  ? Icons.visibility_rounded
                                  : Icons.visibility_off_rounded,
                            ),
                          ),
                          onFieldSubmitted: (_) => _finish(),
                          validator: (value) {
                            final pin = _pinController.text.trim();
                            final repeat = value?.trim() ?? '';
                            if (pin.isEmpty && repeat.isEmpty) return null;
                            if (repeat != pin) return 'PIN alanları eşleşmiyor.';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  if (_submitError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _submitError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (value) => setState(() => _page = value),
                children: pages,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Row(
                children: [
                  for (var i = 0; i < pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      margin: const EdgeInsets.only(right: 7),
                      width: _page == i ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _page == i ? AppTheme.blue : Colors.white24,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _saving
                        ? null
                        : _page == pages.length - 1
                        ? _finish
                        : () => _pageController.nextPage(
                            duration: const Duration(milliseconds: 320),
                            curve: Curves.easeOutCubic,
                          ),
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _page == pages.length - 1
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                          ),
                    label: Text(
                      _saving
                          ? 'Hazırlanıyor…'
                          : _page == pages.length - 1
                          ? 'Başla'
                          : 'İleri',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 80),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppTheme.blue.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.blue.withValues(alpha: .3)),
            ),
            child: Icon(icon, color: AppTheme.blue, size: 48),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, height: 1.45),
          ),
        ],
      ),
    );
  }
}

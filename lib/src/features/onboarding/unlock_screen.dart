import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hesapca/src/app/app_router.dart';
import 'package:hesapca/src/app/design_tokens.dart';
import 'package:hesapca/src/shared/brand_mark.dart';
import 'package:hesapca/src/shared/forms.dart';

class UnlockScreen extends ConsumerStatefulWidget {
  const UnlockScreen({super.key});

  @override
  ConsumerState<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends ConsumerState<UnlockScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  final _pinFocus = FocusNode();

  String? _error;
  bool _unlocking = false;
  bool _hidePin = true;

  @override
  void dispose() {
    _pinController.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    if (_unlocking) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _unlocking = true);
    try {
      final ok = await ref
          .read(authServiceProvider)
          .verifyPin(_pinController.text.trim());
      if (!mounted) return;
      if (ok) {
        context.go('/app/dashboard');
        return;
      }
      setState(() => _error = 'PIN hatalı. Tekrar deneyin.');
      _pinController.clear();
      _pinFocus.requestFocus();
      _formKey.currentState?.validate();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Giriş doğrulanamadı: $error');
    } finally {
      if (mounted) setState(() => _unlocking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - AppSpacing.lg * 2)
                    .clamp(0, double.infinity).toDouble(),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: AutofillGroup(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(child: BrandMark(compact: true)),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Hesapça',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          const Text(
                            'Devam etmek için uygulama PIN’inizi girin.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppTextFormField(
                            controller: _pinController,
                            focusNode: _pinFocus,
                            autofocus: true,
                            label: 'PIN',
                            keyboardType: TextInputType.number,
                            inputFormatters: pinFormatters,
                            maxLength: 6,
                            obscureText: _hidePin,
                            textInputAction: TextInputAction.done,
                            enabled: !_unlocking,
                            prefixIcon: const Icon(Icons.pin_rounded),
                            suffixIcon: IconButton(
                              tooltip: _hidePin ? 'PIN’i göster' : 'PIN’i gizle',
                              onPressed: _unlocking
                                  ? null
                                  : () => setState(() => _hidePin = !_hidePin),
                              icon: Icon(
                                _hidePin
                                    ? Icons.visibility_rounded
                                    : Icons.visibility_off_rounded,
                              ),
                            ),
                            onChanged: (_) {
                              if (_error != null) {
                                setState(() => _error = null);
                              }
                            },
                            onFieldSubmitted: (_) => _unlock(),
                            validator: (value) {
                              final pin = value?.trim() ?? '';
                              if (pin.length < 4) {
                                return 'PIN en az 4 rakam olmalı.';
                              }
                              return _error;
                            },
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          FilledButton.icon(
                            onPressed: _unlocking ? null : _unlock,
                            icon: _unlocking
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.login_rounded),
                            label: Text(
                              _unlocking ? 'Doğrulanıyor…' : 'Uygulamayı aç',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

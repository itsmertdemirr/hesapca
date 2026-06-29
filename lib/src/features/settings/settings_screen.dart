import 'package:hesapca/src/app/app_metadata.dart';
import 'package:hesapca/src/app/app_router.dart';
import 'package:hesapca/src/app/app_theme.dart';
import 'package:hesapca/src/app/design_tokens.dart';
import 'package:hesapca/src/data/providers.dart';
import 'package:hesapca/src/export/accounting_export_service.dart';
import 'package:hesapca/src/shared/app_scaffold.dart';
import 'package:hesapca/src/shared/cards.dart';
import 'package:hesapca/src/shared/forms.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _biometric = false;
  bool _loading = true;
  AccountingExportFormat? _exporting;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final auth = ref.read(authServiceProvider);
      final biometric = await auth.biometricEnabled();
      if (mounted) setState(() => _biometric = biometric);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Güvenlik ayarları okunamadı: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setBiometric(bool value) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final auth = ref.read(authServiceProvider);
      if (value && !await auth.hasPin()) {
        throw StateError('Biyometrik girişten önce bir PIN oluşturun.');
      }
      if (value && !await auth.canUseBiometric()) {
        throw StateError('Bu cihazda kullanılabilir biyometrik doğrulama yok.');
      }
      await auth.setBiometricEnabled(value);
      if (mounted) setState(() => _biometric = value);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Rect? _shareOrigin() {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    return renderObject.localToGlobal(Offset.zero) & renderObject.size;
  }

  Future<void> _export(AccountingExportFormat format) async {
    if (_exporting != null) return;
    setState(() => _exporting = format);
    try {
      final service = ref.read(accountingExportServiceProvider);
      if (format == AccountingExportFormat.pdf) {
        await service.sharePdf(
          sharePositionOrigin: _shareOrigin(),
        );
      } else {
        await service.shareExcel(
          sharePositionOrigin: _shareOrigin(),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            format == AccountingExportFormat.pdf
                ? 'PDF raporu hazırlandı.'
                : 'Excel çalışma kitabı hazırlandı.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Dışa aktarma başarısız: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = null);
    }
  }

  Future<void> _openDeveloperProfile() async {
    const profileUrl = 'https://github.com/itsmertdemirr';
    final uri = Uri.parse(profileUrl);

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (opened) return;
    } catch (_) {
      // Bağlantı açılamazsa adres panoya kopyalanır.
    }

    await _copyDeveloperProfile();
  }

  Future<void> _copyDeveloperProfile() async {
    await Clipboard.setData(
      const ClipboardData(text: 'https://github.com/itsmertdemirr'),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('GitHub profili panoya kopyalandı.')),
    );
  }

  Future<void> _changePin() async {
    final changed = await showAppFormDialog<bool>(
      context: context,
      title: 'PIN değiştir',
      child: const _PinChangeForm(),
      barrierDismissible: false,
    );
    if (!mounted || changed != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('PIN güvenli şekilde güncellendi')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Ayarlar',
      subtitle: 'Güvenlik, yerelleştirme ve veri tercihleri',
      child: Column(
        children: [
          SectionCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  minTileHeight: AppSizing.touchTarget,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.pin_rounded, color: AppTheme.blue),
                  title: const Text('PIN kilidi'),
                  subtitle: const Text(
                    'Yerel verileri uygulama açılışında korur',
                  ),
                  trailing: FilledButton(
                    onPressed: _changePin,
                    child: const Text('Yenile'),
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _biometric,
                  onChanged: _loading ? null : _setBiometric,
                  title: const Text('Biyometrik açılış'),
                  subtitle: const Text('Desteklenen cihazlarda hızlı giriş'),
                  secondary: const Icon(Icons.fingerprint_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SectionCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ListTile(
                  minTileHeight: AppSizing.touchTarget,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.language_rounded, color: AppTheme.green),
                  title: Text('Dil ve para birimi'),
                  subtitle: Text('Türkçe, TRY / ₺'),
                ),
                const Divider(),
                const ListTile(
                  minTileHeight: AppSizing.touchTarget,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.storage_rounded, color: AppTheme.amber),
                  title: Text('Veri saklama'),
                  subtitle: Text('Offline SQLite veritabanı'),
                ),
                const Divider(),
                ListTile(
                  minTileHeight: AppSizing.touchTarget,
                  contentPadding: EdgeInsets.zero,
                  enabled: _exporting == null,
                  leading: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: AppTheme.red,
                  ),
                  title: const Text('PDF raporu oluştur'),
                  subtitle: const Text(
                    'Finansal özet, hareketler, cariler, faturalar ve stok',
                  ),
                  trailing: _exporting == AccountingExportFormat.pdf
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.ios_share_rounded),
                  onTap: () => _export(AccountingExportFormat.pdf),
                ),
                const Divider(),
                ListTile(
                  minTileHeight: AppSizing.touchTarget,
                  contentPadding: EdgeInsets.zero,
                  enabled: _exporting == null,
                  leading: const Icon(
                    Icons.table_view_rounded,
                    color: AppTheme.green,
                  ),
                  title: const Text('Excel çalışma kitabı oluştur'),
                  subtitle: const Text(
                    'Özet, Cariler, Hareketler, Faturalar ve Stok sayfaları',
                  ),
                  trailing: _exporting == AccountingExportFormat.excel
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.ios_share_rounded),
                  onTap: () => _export(AccountingExportFormat.excel),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SectionCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Uygulama ve geliştirici',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                const ListTile(
                  key: ValueKey('applicationInfoTile'),
                  minTileHeight: AppSizing.touchTarget,
                  contentPadding: EdgeInsets.zero,
                  leading: _AppIdentityMark(),
                  title: Text(
                    AppMetadata.versionLabel,
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    'KOBİ ve esnaflar için çevrimdışı çalışan modern ön muhasebe uygulaması.',
                  ),
                ),
                const Divider(),
                const ListTile(
                  key: ValueKey('developerIdentityTile'),
                  minTileHeight: AppSizing.touchTarget,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.code_rounded, color: AppTheme.blue),
                  title: Text(
                    'Mert Demir',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text('Uygulama geliştiricisi • Flutter / Mobil'),
                ),
                const Divider(),
                ListTile(
                  key: const ValueKey('developerGithubTile'),
                  minTileHeight: AppSizing.touchTarget,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.account_tree_outlined,
                    color: AppTheme.green,
                  ),
                  title: const Text('GitHub profili'),
                  subtitle: const Text('@itsmertdemirr'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 20),
                  onTap: _openDeveloperProfile,
                  onLongPress: _copyDeveloperProfile,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppIdentityMark extends StatelessWidget {
  const _AppIdentityMark();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Hesapça uygulama simgesi',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        child: Image.asset(
          'assets/branding/app_icon.png',
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

class _PinChangeForm extends ConsumerStatefulWidget {
  const _PinChangeForm();

  @override
  ConsumerState<_PinChangeForm> createState() => _PinChangeFormState();
}

class _PinChangeFormState extends ConsumerState<_PinChangeForm> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _newPin = TextEditingController();
  final _repeat = TextEditingController();

  bool _saving = false;
  bool? _hasExistingPin;
  bool _hideCurrent = true;
  bool _hideNew = true;
  bool _hideRepeat = true;
  String? _authError;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadPinState();
  }

  Future<void> _loadPinState() async {
    if (mounted) setState(() => _loadError = null);
    try {
      final value = await ref.read(authServiceProvider).hasPin();
      if (mounted) setState(() => _hasExistingPin = value);
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = 'PIN durumu okunamadı: $error');
    }
  }

  @override
  void dispose() {
    _current.dispose();
    _newPin.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _hasExistingPin == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _authError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    try {
      final ok = await ref
          .read(authServiceProvider)
          .changePin(
            currentPin: _hasExistingPin! ? _current.text.trim() : null,
            newPin: _newPin.text.trim(),
            allowBiometric: true,
          );
      if (!mounted) return;
      if (!ok) {
        setState(() => _authError = 'Mevcut PIN doğrulanamadı.');
        _current.clear();
        _formKey.currentState?.validate();
        return;
      }
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _authError = 'PIN güncellenemedi: $error');
      _formKey.currentState?.validate();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasExistingPin == null) {
      if (_loadError != null) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: Theme.of(context).colorScheme.error,
              size: 48,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(_loadError!, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.xs,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Kapat'),
                ),
                FilledButton.icon(
                  onPressed: _loadPinState,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Tekrar dene'),
                ),
              ],
            ),
          ],
        );
      }
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return AutofillGroup(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_hasExistingPin!) ...[
              AppTextFormField(
                controller: _current,
                label: 'Mevcut PIN *',
                keyboardType: TextInputType.number,
                inputFormatters: pinFormatters,
                textInputAction: TextInputAction.next,
                obscureText: _hideCurrent,
                maxLength: 6,
                enabled: !_saving,
                prefixIcon: const Icon(Icons.lock_rounded),
                suffixIcon: IconButton(
                  tooltip: _hideCurrent
                      ? 'Mevcut PIN’i göster'
                      : 'Mevcut PIN’i gizle',
                  onPressed: _saving
                      ? null
                      : () => setState(() => _hideCurrent = !_hideCurrent),
                  icon: Icon(
                    _hideCurrent
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                ),
                onChanged: (_) {
                  if (_authError != null) setState(() => _authError = null);
                },
                validator: (value) {
                  if ((value ?? '').length < 4) {
                    return 'Mevcut PIN en az 4 rakam olmalı.';
                  }
                  return _authError;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            AppTextFormField(
              controller: _newPin,
              label: 'Yeni PIN *',
              helperText: '4-6 rakam',
              keyboardType: TextInputType.number,
              inputFormatters: pinFormatters,
              textInputAction: TextInputAction.next,
              obscureText: _hideNew,
              maxLength: 6,
              enabled: !_saving,
              prefixIcon: const Icon(Icons.pin_rounded),
              suffixIcon: IconButton(
                tooltip: _hideNew ? 'Yeni PIN’i göster' : 'Yeni PIN’i gizle',
                onPressed: _saving
                    ? null
                    : () => setState(() => _hideNew = !_hideNew),
                icon: Icon(
                  _hideNew
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                ),
              ),
              onChanged: (_) => _formKey.currentState?.validate(),
              validator: (value) {
                final pin = value?.trim() ?? '';
                if (pin.length < 4) return 'Yeni PIN en az 4 rakam olmalı.';
                if (_hasExistingPin! && pin == _current.text.trim()) {
                  return 'Yeni PIN mevcut PIN ile aynı olmamalı.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextFormField(
              controller: _repeat,
              label: 'Yeni PIN tekrar *',
              keyboardType: TextInputType.number,
              inputFormatters: pinFormatters,
              textInputAction: TextInputAction.done,
              obscureText: _hideRepeat,
              maxLength: 6,
              enabled: !_saving,
              prefixIcon: const Icon(Icons.check_circle_rounded),
              suffixIcon: IconButton(
                tooltip: _hideRepeat
                    ? 'PIN tekrarını göster'
                    : 'PIN tekrarını gizle',
                onPressed: _saving
                    ? null
                    : () => setState(() => _hideRepeat = !_hideRepeat),
                icon: Icon(
                  _hideRepeat
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                ),
              ),
              onFieldSubmitted: (_) => _save(),
              validator: (value) {
                if ((value ?? '').trim() != _newPin.text.trim()) {
                  return 'Yeni PIN alanları eşleşmiyor.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            DialogActions(
              onSave: _save,
              saving: _saving,
              saveLabel: 'PIN’i güncelle',
            ),
          ],
        ),
      ),
    );
  }
}

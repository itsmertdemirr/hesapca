import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hesapca/src/app/design_tokens.dart';

InputDecoration fieldDecoration(String label, {String? helperText}) {
  return InputDecoration(
    labelText: label,
    helperText: helperText,
    floatingLabelBehavior: FloatingLabelBehavior.auto,
    errorMaxLines: 2,
  );
}

List<TextInputFormatter> get pinFormatters => <TextInputFormatter>[
  FilteringTextInputFormatter.digitsOnly,
  LengthLimitingTextInputFormatter(6),
];

List<TextInputFormatter> get phoneFormatters => <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'[0-9+()\-\s]')),
  LengthLimitingTextInputFormatter(20),
];

List<TextInputFormatter> get taxNumberFormatters => <TextInputFormatter>[
  FilteringTextInputFormatter.digitsOnly,
  LengthLimitingTextInputFormatter(11),
];

List<TextInputFormatter> get moneyFormatters => <TextInputFormatter>[
  const LocaleNumberInputFormatter(decimalPlaces: 2, allowNegative: true),
];

List<TextInputFormatter> get positiveMoneyFormatters => <TextInputFormatter>[
  const LocaleNumberInputFormatter(decimalPlaces: 2),
];

List<TextInputFormatter> get decimalFormatters => <TextInputFormatter>[
  const LocaleNumberInputFormatter(decimalPlaces: 3),
];

List<TextInputFormatter> get percentageFormatters => <TextInputFormatter>[
  const LocaleNumberInputFormatter(decimalPlaces: 2, maxIntegerDigits: 3),
];

class LocaleNumberInputFormatter extends TextInputFormatter {
  const LocaleNumberInputFormatter({
    required this.decimalPlaces,
    this.allowNegative = false,
    this.maxIntegerDigits = 12,
  });

  final int decimalPlaces;
  final bool allowNegative;
  final int maxIntegerDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty || (allowNegative && text == '-')) {
      return newValue;
    }

    final sign = allowNegative ? '-?' : '';
    final pattern = RegExp(
      '^$sign[0-9]{0,$maxIntegerDigits}([,.][0-9]{0,$decimalPlaces})?\$',
    );
    return pattern.hasMatch(text) ? newValue : oldValue;
  }
}

String? validateRequiredText(String? value, String fieldName, {int min = 1}) {
  final text = value?.trim() ?? '';
  if (text.length < min) {
    return '$fieldName gerekli.';
  }
  return null;
}

String? validateOptionalEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return null;
  final expression = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  return expression.hasMatch(email) ? null : 'Geçerli bir e-posta girin.';
}

String? validateOptionalPhone(String? value) {
  final phone = value?.replaceAll(RegExp(r'\D'), '') ?? '';
  if (phone.isEmpty) return null;
  return phone.length >= 10 ? null : 'Telefon numarası en az 10 hane olmalı.';
}

String? validateOptionalTaxNumber(String? value) {
  final taxNumber = value?.trim() ?? '';
  if (taxNumber.isEmpty) return null;
  if (taxNumber.length != 10 && taxNumber.length != 11) {
    return 'Vergi/T.C. numarası 10 veya 11 hane olmalı.';
  }
  return null;
}

String? validateMoney(
  String? value, {
  required String fieldName,
  bool required = false,
  bool allowNegative = false,
}) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return required ? '$fieldName gerekli.' : null;
  var normalized = text
      .replaceAll('−', '-')
      .replaceAll(RegExp(r'[^0-9,.-]'), '');
  final comma = normalized.lastIndexOf(',');
  final dot = normalized.lastIndexOf('.');
  if (comma >= 0 && dot >= 0) {
    normalized = comma > dot
        ? normalized.replaceAll('.', '').replaceAll(',', '.')
        : normalized.replaceAll(',', '');
  } else if (comma >= 0) {
    normalized = normalized.replaceAll(',', '.');
  }
  final number = double.tryParse(normalized);
  if (number == null || !number.isFinite) {
    return 'Geçerli bir $fieldName girin.';
  }
  if (!allowNegative && number < 0) return '$fieldName negatif olamaz.';
  if (required && number <= 0) return '$fieldName sıfırdan büyük olmalı.';
  return null;
}

String? validateDecimal(
  String? value, {
  required String fieldName,
  bool required = false,
  double? min,
  double? max,
}) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return required ? '$fieldName gerekli.' : null;
  final number = double.tryParse(text.replaceAll(',', '.'));
  if (number == null) return 'Geçerli bir $fieldName girin.';
  if (min != null && number < min) return '$fieldName en az $min olmalı.';
  if (max != null && number > max) return '$fieldName en fazla $max olmalı.';
  return null;
}

String? validatePercentage(
  String? value, {
  required String fieldName,
  double max = 100,
}) {
  return validateDecimal(
    value,
    fieldName: fieldName,
    min: 0,
    max: max,
  );
}

class AppTextFormField extends StatelessWidget {
  const AppTextFormField({
    super.key,
    required this.controller,
    required this.label,
    this.helperText,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.textInputAction,
    this.obscureText = false,
    this.onChanged,
    this.onFieldSubmitted,
    this.prefixIcon,
    this.suffixIcon,
    this.semanticLabel,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.focusNode,
    this.autofocus = false,
    this.enabled = true,
    this.readOnly = false,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.enableSuggestions = true,
    this.autocorrect = true,
  });

  final TextEditingController controller;
  final String label;
  final String? helperText;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? semanticLabel;
  final int? maxLength;
  final int maxLines;
  final int? minLines;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool enabled;
  final bool readOnly;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final bool enableSuggestions;
  final bool autocorrect;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? label,
      textField: true,
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        enabled: enabled,
        readOnly: readOnly,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textInputAction: textInputAction,
        obscureText: obscureText,
        obscuringCharacter: '•',
        enableSuggestions: obscureText ? false : enableSuggestions,
        autocorrect: obscureText ? false : autocorrect,
        validator: validator,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        onChanged: onChanged,
        onFieldSubmitted: onFieldSubmitted,
        maxLength: maxLength,
        maxLines: obscureText ? 1 : maxLines,
        minLines: obscureText ? 1 : minLines,
        textCapitalization: textCapitalization,
        autofillHints: autofillHints,
        decoration: fieldDecoration(label, helperText: helperText).copyWith(
          prefixIcon: prefixIcon,
          suffixIcon: suffixIcon,
          counterText: maxLength == null ? null : '',
        ),
      ),
    );
  }
}

Future<T?> showAppFormDialog<T>({
  required BuildContext context,
  required String title,
  required Widget child,
  List<Widget> actions = const [],
  bool barrierDismissible = true,
}) async {
  Future<T?>? routeCompleted;

  final result = await showDialog<T>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: barrierDismissible,
    builder: (dialogContext) {
      // showDialog's Future resolves as soon as Navigator.pop is called, while
      // the dialog can still be mounted during its reverse transition. Callers
      // in this project dispose locally-owned TextEditingControllers after this
      // helper completes. Waiting for ModalRoute.completed guarantees the
      // overlay entries are gone before those controllers are disposed.
      routeCompleted ??= ModalRoute.of<T>(dialogContext)?.completed;

      final mediaQuery = MediaQuery.of(dialogContext);
      final insets = mediaQuery.viewInsets;
      final horizontalPadding = mediaQuery.size.width < 420
          ? AppSpacing.sm
          : AppSpacing.md;
      final verticalPadding = AppSpacing.sm;
      final availableHeight = math.max(
        120.0,
        mediaQuery.size.height - insets.bottom - (verticalPadding * 2),
      );

      return AnimatedPadding(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          verticalPadding,
          horizontalPadding,
          verticalPadding + insets.bottom,
        ),
        child: SafeArea(
          child: Dialog(
            insetPadding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: AppSizing.dialogMaxWidth,
                maxHeight: availableHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(dialogContext).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ),
                        if (barrierDismissible)
                          IconButton(
                            tooltip: 'Kapat',
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Flexible(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: child,
                      ),
                    ),
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: actions,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  final completed = routeCompleted;
  if (completed != null) {
    await completed;
  }
  return result;
}

class DialogActions extends StatelessWidget {
  const DialogActions({
    super.key,
    required this.onSave,
    this.saving = false,
    this.saveLabel = 'Kaydet',
    this.onCancel,
  });

  final Future<void> Function() onSave;
  final bool saving;
  final String saveLabel;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        TextButton(
          onPressed: saving
              ? null
              : onCancel ?? () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton.icon(
          onPressed: saving ? null : onSave,
          icon: saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_rounded, semanticLabel: 'Kaydet'),
          label: Text(saving ? 'Kaydediliyor…' : saveLabel),
        ),
      ],
    );
  }
}

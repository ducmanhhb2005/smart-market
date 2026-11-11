import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';

/// A labelled text field (Figma: label above a white rounded field).
///
/// For pickers (date, unit, storage place) set [readOnly] and [onTap], and
/// show the chosen value through [controller].
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.initialValue,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.onTap,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.autofillHints,
    this.suffixIcon,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled = true,
    this.autofocus = false,
    this.maxLines = 1,
  });

  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? initialValue;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final VoidCallback? onTap;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final Widget? suffixIcon;
  final bool obscureText;
  final bool readOnly;
  final bool enabled;
  final bool autofocus;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The label is announced with the field (below) instead of as a
        // separate text, so screen readers don't read a bare "text field"
        // (UI-8). A suffix button keeps its own node.
        ExcludeSemantics(child: Text(label, style: textTheme.labelMedium)),
        const SizedBox(height: AppSpacing.xs + 2),
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            initialValue: initialValue,
            validator: validator,
            onChanged: onChanged,
            onFieldSubmitted: onFieldSubmitted,
            onTap: onTap,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            inputFormatters: inputFormatters,
            autofillHints: autofillHints,
            obscureText: obscureText,
            readOnly: readOnly,
            enabled: enabled,
            autofocus: autofocus,
            maxLines: obscureText ? 1 : maxLines,
            style: textTheme.bodyMedium,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: InputDecoration(hintText: hint, suffixIcon: suffixIcon),
          ),
        ),
      ],
    );
  }
}

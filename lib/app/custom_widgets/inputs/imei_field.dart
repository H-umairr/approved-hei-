import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_colors.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';
import '../../mvvm/model/imei.dart';

/// Keeps only IMEI digits, formatted `35 693803 564380 9`. A paste (a jump of
/// more than one character) is searched for a real IMEI first, so
/// "IMEI1: 35-693803-564380-9" becomes the right 15 digits (journey 10).
class ImeiInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final pasted = newValue.text.length - oldValue.text.length > 1;
    var digits = '';
    if (pasted) {
      final found = Imei.findAll(newValue.text);
      digits = found.isNotEmpty ? found.first : Imei.clean(newValue.text);
    } else {
      digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    }
    if (digits.length > 15) digits = digits.substring(0, 15);
    final text = Imei.format(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// The IMEI box on the midnight hero card: a dark inset field (#26262B),
/// white tabular digits, muted hint, lime cursor and a lime focus ring.
class ImeiField extends StatelessWidget {
  const ImeiField({
    super.key,
    required this.controller,
    this.focusNode,
    this.onSubmitted,
    this.onChanged,
    this.trailing,
    this.onDark = true,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Widget? trailing;

  /// Sits on the midnight hero card (dark fill) or on a plain surface.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fill = onDark ? p.heroField : p.surface;
    final ink = onDark ? p.onHero : p.text;
    final hint = onDark ? p.onHeroMuted : p.textTertiary;
    final accent = onDark ? AppColors.lime : p.primaryText;
    Widget box(bool focused) => AnimatedContainer(
      duration: Motion.fast,
      curve: Motion.standard,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: Radii.mdAll,
        border: Border.all(
          color: focused
              ? accent.withValues(alpha: onDark ? 0.7 : 1)
              : (onDark ? AppColors.white.withValues(alpha: 0.06) : p.border),
          width: focused ? 1.4 : 1,
        ),
      ),
      padding: const EdgeInsets.only(left: Space.md, right: Space.xxs),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('imeiField'),
              controller: controller,
              focusNode: focusNode,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [ImeiInputFormatter()],
              onSubmitted: onSubmitted,
              onChanged: onChanged,
              style: AppTextStyles.imei.copyWith(color: ink, fontSize: 18),
              cursorColor: accent,
              keyboardAppearance: onDark || p.isDark ? Brightness.dark : Brightness.light,
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                hintText: '15 digit IMEI',
                hintStyle: AppTextStyles.body.copyWith(color: hint, fontSize: 16),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
    final f = focusNode;
    if (f == null) return box(false);
    return ListenableBuilder(listenable: f, builder: (_, _) => box(f.hasFocus));
  }
}

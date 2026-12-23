import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'menu_items.dart';

/// White rounded card with the web panel's soft border.
class TkCard extends StatelessWidget {
  const TkCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.onTap,
  });
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDF2F7)),
        boxShadow: const [
          BoxShadow(color: Color(0x0F0F172A), blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      child: child,
    );
    return Padding(
      padding: margin,
      child: onTap == null
          ? card
          : InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap, child: card),
    );
  }
}

/// Section heading used above cards.
class TkSectionTitle extends StatelessWidget {
  const TkSectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Coloured pill (order status, product status, ticket status ...).
class TkBadge extends StatelessWidget {
  const TkBadge(this.label, {super.key, this.color = AppColors.slate500});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

/// Status / filter tabs: one horizontal, scrollable row of chips (like the web panel's order tabs).
/// The selected chip is solid orange; each chip can carry a count. [icons] / [iconColors] are
/// accepted so callers do not change, but the professional look shows text and counts only.
class TkTabPills extends StatelessWidget {
  const TkTabPills({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.counts,
    this.icons,
    this.iconColors,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final List<int>? counts;
  final List<IconData>? icons;
  final List<Color>? iconColors;

  @override
  Widget build(BuildContext context) {
    final n = labels.length;
    final first = n <= 4 ? n : (n + 1) ~/ 2;
    Widget row(int from, int to) => Row(
          children: [
            for (var i = from; i < to; i++) ...[
              if (i > from) const SizedBox(width: 8),
              Expanded(child: _chip(i)),
            ],
          ],
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          row(0, first),
          if (first < n) ...[const SizedBox(height: 8), row(first, n)],
        ],
      ),
    );
  }

  Widget _chip(int i) {
    final on = i == selected;
    final hasCount = counts != null && i < counts!.length;
    return GestureDetector(
      onTap: () => onChanged(i),
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          gradient: on
              ? const LinearGradient(colors: [Color(0xFFFFB63D), AppColors.primary], begin: Alignment.topCenter, end: Alignment.bottomCenter)
              : null,
          color: on ? null : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? AppColors.primary : AppColors.line),
          boxShadow: on
              ? const [BoxShadow(color: Color(0x40F49A00), blurRadius: 10, offset: Offset(0, 4))]
              : const [BoxShadow(color: Color(0x0A0F172A), blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  labels[i],
                  maxLines: 1,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: on ? Colors.white : AppColors.slate700),
                ),
              ),
            ),
            if (hasCount) ...[
              const SizedBox(width: 5),
              Container(
                constraints: const BoxConstraints(minWidth: 24),
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 7),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? Colors.white : const Color(0xFFE8EDF3),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  '${counts![i]}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: on ? AppColors.primaryDark : AppColors.slate700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Number tile used on the dashboard / KPI / wallet summaries.
class TkStatTile extends StatelessWidget {
  const TkStatTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color = AppColors.primary,
    this.caption,
  });
  final String label;
  final String value;
  final IconData? icon;
  final Color color;
  final String? caption;

  /// Compact tile: icon, value and label in one row (use with a grid aspect ratio of about 3).
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
        boxShadow: const [BoxShadow(color: Color(0x0A0F172A), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Row(
        children: [
          if (icon != null) ...[IconTile(icon: icon!, color: color, size: 30), const SizedBox(width: 8)],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.slate900)),
                ),
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.slate500)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Labelled text field in the web form style.
class TkTextField extends StatelessWidget {
  const TkTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.keyboardType,
    this.obscure = false,
    this.maxLines = 1,
    this.prefixIcon,
    this.suffix,
    this.readOnly = false,
    this.maxLength,
    this.initialValue,
  });
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscure;
  final int maxLines;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool readOnly;
  final int? maxLength;
  final String? initialValue;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          initialValue: controller == null ? initialValue : null,
          keyboardType: keyboardType,
          obscureText: obscure,
          maxLines: maxLines,
          maxLength: maxLength,
          readOnly: readOnly,
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 20),
            suffixIcon: suffix,
          ),
        ),
      ],
    );
  }
}

/// Dropdown in the same style as [TkTextField].
class TkDropdown extends StatelessWidget {
  const TkDropdown({
    super.key,
    required this.label,
    required this.items,
    this.value,
    this.onChanged,
    this.hint,
  });
  final String label;
  final List<String> items;
  final String? value;
  final ValueChanged<String?>? onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          hint: hint == null ? null : Text(hint!),
          items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i))],
          onChanged: onChanged ?? (_) {},
        ),
      ],
    );
  }
}

/// Search box used on list pages (same as the web order search).
class TkSearchField extends StatelessWidget {
  const TkSearchField({super.key, this.hint = 'Search here...', this.onChanged});
  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c),
        );
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
        prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF94A3B8)),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        enabledBorder: b(AppColors.borderSoft),
        border: b(AppColors.borderSoft),
        focusedBorder: b(AppColors.primary),
      ),
    );
  }
}

class TkEmptyState extends StatelessWidget {
  const TkEmptyState({super.key, required this.message, this.icon = Icons.inbox_outlined});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTile(icon: icon, color: AppColors.primary, size: 64),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

/// Full-width primary button.
class TkButton extends StatelessWidget {
  const TkButton(this.label, {super.key, this.onPressed, this.outlined = false, this.icon, this.danger = false});
  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final bool danger;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
        Text(label),
      ],
    );
    if (outlined) {
      return OutlinedButton(
        onPressed: onPressed ?? () {},
        style: danger
            ? OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
              )
            : null,
        child: child,
      );
    }
    return ElevatedButton(
      onPressed: onPressed ?? () {},
      style: danger ? ElevatedButton.styleFrom(backgroundColor: AppColors.danger) : null,
      child: child,
    );
  }
}

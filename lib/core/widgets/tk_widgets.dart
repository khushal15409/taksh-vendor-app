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
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

/// Status / filter buttons exactly like the web panel's order tabs: two per row,
/// the selected one is an orange gradient, each with an optional count badge.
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = (c.maxWidth - 10) / 2;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < labels.length; i++) SizedBox(width: w, child: _button(i)),
            ],
          );
        },
      ),
    );
  }

  Widget _button(int i) {
    final on = i == selected;
    final fg = on ? Colors.white : AppColors.slate900;
    final hasCount = counts != null && i < counts!.length;
    final icon = icons != null && i < icons!.length ? icons![i] : null;
    return GestureDetector(
      onTap: () => onChanged(i),
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          gradient: on
              ? const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFFFF8A00), Color(0xFFF06A00)],
                )
              : null,
          color: on ? null : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: on ? const Color(0x66F06A00) : const Color(0x140F172A),
              blurRadius: on ? 14 : 10,
              offset: Offset(0, on ? 5 : 3),
            ),
          ],
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              IconTile(
                icon: icon,
                color: iconColors != null && i < iconColors!.length ? iconColors![i] : AppColors.primary,
                size: 34,
                onDark: on,
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                labels[i],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg),
              ),
            ),
            if (hasCount) ...[
              const SizedBox(width: 4),
              Container(
                constraints: const BoxConstraints(minWidth: 26),
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? Colors.white : const Color(0xFFEEF2F6),
                  shape: BoxShape.rectangle,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  '${counts![i]}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: on ? const Color(0xFFF06A00) : AppColors.slate900,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 2),
            Icon(Icons.chevron_right, size: 20, color: on ? Colors.white : AppColors.slate500),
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

  @override
  Widget build(BuildContext context) {
    return TkCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) IconTile(icon: icon!, color: color, size: 36),
              if (icon != null) const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.slate500, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(caption!, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ],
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
          borderRadius: BorderRadius.circular(16),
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
            IconTile(icon: icon, color: AppColors.primary, size: 72),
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

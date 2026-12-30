import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/documentation_repository.dart';

const _body = TextStyle(fontSize: 13, color: AppColors.textBody, height: 1.5);
const _bold = TextStyle(fontWeight: FontWeight.w700, color: AppColors.slate900);
const _orange = Color(0xFFB4730A);
const _violet = Color(0xFF7C3AED);

/// Text and background of a tone, as on the web panel.
(Color, Color) docTone(String tone) => switch (tone) {
      'blue' => (const Color(0xFF2563EB), const Color(0xFFEEF3FF)),
      'orange' => (_orange, const Color(0xFFFFF6E8)),
      'violet' => (_violet, const Color(0xFFF3EEFF)),
      'green' => (const Color(0xFF0B8443), const Color(0xFFECF8F1)),
      _ => (const Color(0xFF475569), const Color(0xFFF7F9FC)),
    };

/// A text whose **double starred** parts are bold.
class DocText extends StatelessWidget {
  const DocText(this.text, {super.key, this.boldColor});
  final String text;
  final Color? boldColor;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(children: [
          for (final (i, part) in text.split('**').indexed)
            TextSpan(text: part, style: i.isOdd ? _bold.copyWith(color: boldColor) : null),
        ]),
        style: _body,
      );
}

class DocBlockView extends StatelessWidget {
  const DocBlockView(this.block, {super.key});
  final DocBlock block;

  @override
  Widget build(BuildContext context) => switch (block) {
        DocLead(:final text) => DocText(text),
        DocHeading(:final text) => Text(text, style: _bold.copyWith(fontSize: 14)),
        DocNote(:final text) => _note(text),
        DocSteps(:final steps) => _steps(steps),
        DocMenu(:final items) => _menu(items),
        DocTable(:final rows, :final head) => _table(rows, head),
        final DocFlow flow => _FlowView(flow),
      };

  Widget _note(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: const BoxDecoration(
          color: Color(0xFFFFF6E8),
          border: Border(left: BorderSide(color: Color(0xFFF49A00), width: 3)),
        ),
        child: DocText(text, boldColor: _orange),
      );

  Widget _steps(List<String> steps) => Column(
        children: [
          for (final (i, step) in steps.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                        child: Text(
                          '${i + 1}',
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 1,
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            color: AppColors.border,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: 3, bottom: i < steps.length - 1 ? 14 : 0),
                      child: DocText(step),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );

  Widget _menu(List<DocItem> items) => Column(
        children: [
          for (final (i, item) in items.indexed)
            _row(
              first: i == 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: _bold.copyWith(fontSize: 13)),
                  const SizedBox(height: 2),
                  DocText(item.text),
                ],
              ),
            ),
        ],
      );

  Widget _table(List<DocItem> rows, List<String> head) {
    Widget cells(Widget a, Widget b) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Expanded(flex: 2, child: a), const SizedBox(width: 12), Expanded(flex: 3, child: b)],
        );
    Widget title(String t) => Text(
          t.toUpperCase(),
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .6, color: AppColors.slate500),
        );
    return Column(
      children: [
        if (head.length == 2) _row(first: true, child: cells(title(head[0]), title(head[1]))),
        for (final (i, r) in rows.indexed)
          _row(
            first: i == 0 && head.length != 2,
            child: cells(Text(r.title, style: _bold.copyWith(fontSize: 13, height: 1.5)), DocText(r.text)),
          ),
      ],
    );
  }

  Widget _row({required bool first, required Widget child}) => Container(
        width: double.infinity,
        padding: EdgeInsets.only(top: first ? 0 : 9, bottom: 9),
        decoration: BoxDecoration(
          border: first ? null : const Border(top: BorderSide(color: AppColors.borderSoft)),
        ),
        child: child,
      );
}

/// The web page's diagram, top to bottom so it can be read on a phone.
class _FlowView extends StatelessWidget {
  const _FlowView(this.flow);
  final DocFlow flow;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 12, color: AppColors.slate500, height: 1.5);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        children: [
          if (flow.out.isNotEmpty) _road(Icons.arrow_downward, flow.out, _orange),
          if (flow.back.isNotEmpty) _road(Icons.arrow_upward, flow.back, _violet),
          if (flow.out.isNotEmpty || flow.back.isNotEmpty) const SizedBox(height: 8),
          for (final (i, box) in flow.boxes.indexed) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.arrow_downward, size: 18, color: flow.out.isEmpty ? const Color(0xFF94A3B8) : const Color(0xFFF49A00)),
                    if (flow.back.isNotEmpty) ...[
                      const SizedBox(width: 22),
                      const Icon(Icons.arrow_upward, size: 18, color: _violet),
                    ],
                  ],
                ),
              ),
            _box(box),
          ],
          if (flow.text.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(flow.text, textAlign: TextAlign.center, style: small.copyWith(fontWeight: FontWeight.w600, color: AppColors.slate700)),
          ],
          if (flow.caption.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(flow.caption, textAlign: TextAlign.center, style: small),
          ],
        ],
      ),
    );
  }

  Widget _road(IconData icon, String text, Color color) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Expanded(child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color))),
          ],
        ),
      );

  Widget _box(DocItem box) {
    final (color, background) = docTone(box.tone);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: .55)),
      ),
      child: Column(
        children: [
          Text(box.title, textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(height: 2),
          Text(box.text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.slate500, height: 1.4)),
        ],
      ),
    );
  }
}

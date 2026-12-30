import 'package:equatable/equatable.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/typedef.dart';
import '../../salesman/data/salesman_call.dart';

/// A title with a text under or beside it. [tone] colours it: blue, orange, violet, green or grey.
class DocItem extends Equatable {
  const DocItem(this.title, this.text, {this.tone = '', this.tag = ''});
  factory DocItem.fromApi(dynamic i) =>
      DocItem(_text(i['title']), _text(i['text']), tone: _text(i['tone']), tag: _text(i['tag']));
  final String title;
  final String text;
  final String tone;
  final String tag;

  @override
  List<Object?> get props => [title, text, tone, tag];
}

/// One piece of a section. In texts, **double stars** are bold.
sealed class DocBlock extends Equatable {
  const DocBlock();

  /// Null for a kind this version of the app does not know.
  static DocBlock? fromApi(dynamic b) {
    List<DocItem> items(String key) => [for (final i in b[key] as List) DocItem.fromApi(i)];
    return switch (b['type']) {
      'lead' => DocLead(_text(b['text'])),
      'heading' => DocHeading(_text(b['text'])),
      'note' => DocNote(_text(b['text'])),
      'steps' => DocSteps([for (final s in b['items'] as List) _text(s)]),
      'menu' => DocMenu(items('items')),
      'table' => DocTable(items('items'), [for (final h in b['head'] as List? ?? const []) _text(h)]),
      'flow' => DocFlow(
          items('boxes'),
          out: _text(b['out']),
          back: _text(b['back']),
          text: _text(b['text']),
          caption: _text(b['caption']),
        ),
      _ => null,
    };
  }
}

class DocLead extends DocBlock {
  const DocLead(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

class DocHeading extends DocBlock {
  const DocHeading(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

class DocNote extends DocBlock {
  const DocNote(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

class DocSteps extends DocBlock {
  const DocSteps(this.steps);
  final List<String> steps;
  @override
  List<Object?> get props => [steps];
}

class DocMenu extends DocBlock {
  const DocMenu(this.items);
  final List<DocItem> items;
  @override
  List<Object?> get props => [items];
}

class DocTable extends DocBlock {
  const DocTable(this.rows, this.head);
  final List<DocItem> rows;

  /// The two column titles, or empty.
  final List<String> head;
  @override
  List<Object?> get props => [rows, head];
}

/// Boxes joined by arrows. [out] and [back] name the road there and, when there is one, the road back.
class DocFlow extends DocBlock {
  const DocFlow(this.boxes, {required this.out, required this.back, required this.text, required this.caption});
  final List<DocItem> boxes;
  final String out;
  final String back;
  final String text;
  final String caption;
  @override
  List<Object?> get props => [boxes, out, back, text, caption];
}

class DocSection extends Equatable {
  const DocSection(this.title, this.icon, this.blocks);
  final String title;
  final String icon;
  final List<DocBlock> blocks;
  @override
  List<Object?> get props => [title, icon, blocks];
}

class DocTab extends Equatable {
  const DocTab(this.label, this.sections);
  final String label;
  final List<DocSection> sections;
  @override
  List<Object?> get props => [label, sections];
}

/// The whole Documentation page.
class Documentation extends Equatable {
  const Documentation({required this.title, required this.intro, required this.panels, required this.tabs});

  factory Documentation.fromApi(Map<dynamic, dynamic> d) => Documentation(
        title: _text(d['title']),
        intro: _text(d['intro']),
        panels: [for (final p in d['panels'] as List) DocItem.fromApi(p)],
        tabs: [
          for (final t in d['tabs'] as List)
            DocTab(_text(t['label']), [
              for (final s in t['sections'] as List)
                DocSection(_text(s['title']), _text(s['icon']), [
                  for (final b in s['blocks'] as List) ?DocBlock.fromApi(b),
                ]),
            ]),
        ],
      );

  final String title;
  final String intro;
  final List<DocItem> panels;
  final List<DocTab> tabs;

  @override
  List<Object?> get props => [title, intro, panels, tabs];
}

/// "How this panel works", the same page for a shop and a salesman; each asks with their own login.
class DocumentationRepository {
  const DocumentationRepository(this._api);
  final ApiClient _api;

  ResultFuture<Documentation> page({required bool salesman}) => salesmanCall(
        () => _api.get(salesman ? ApiConstants.salesmanDocumentation : ApiConstants.documentation),
        (body) => Documentation.fromApi(body['data'] as Map),
      );
}

String _text(dynamic v) => v == null ? '' : '$v';

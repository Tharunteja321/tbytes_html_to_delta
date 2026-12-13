// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.
//
// Adapted from `vsc_quill_delta_to_html` (MIT, Visual Systems Corporation).
// See THIRD_PARTY_NOTICES.md.

import 'package:collection/collection.dart';

import 'mention.dart';
import 'value_helpers.dart';
import 'value_types.dart';

/// The formatting attributes attached to one Delta operation.
///
/// Quill describes formatting as a flat map, for example
/// `{'bold': true, 'color': '#ff0000'}`. This class keeps that exact map in
/// [attrs] (so it can be written straight into a Delta) and adds typed
/// getters and setters on top of it, so you do not have to remember the string
/// keys or cast values by hand.
///
/// Setting a property to `null` removes it from the map.
///
/// ```dart
/// final TbytesOpAttributes attrs = TbytesOpAttributes(bold: true)
///   ..color = '#ff0000'
///   ..header = 2;
/// print(attrs.attrs); // {bold: true, color: #ff0000, header: 2}
/// ```
class TbytesOpAttributes {
  /// Creates an attribute set. Only the arguments you pass are stored.
  TbytesOpAttributes({
    String? background,
    String? color,
    String? font,
    String? size,
    String? width,
    String? link,
    bool? bold,
    bool? italic,
    bool? underline,
    bool? strike,
    TbytesScriptType? script,
    bool? code,
    TbytesListType? list,
    bool? blockquote,
    num? header,
    TbytesAlignType? align,
    TbytesDirectionType? direction,
    num? indent,
    String? table,
    bool? mentions,
    TbytesMention? mention,
    String? target,
    String? rel,
    bool? renderAsBlock,
  }) {
    this.background = background;
    this.color = color;
    this.font = font;
    this.size = size;
    this.width = width;
    this.link = link;
    this.bold = bold;
    this.italic = italic;
    this.underline = underline;
    this.strike = strike;
    this.script = script;
    this.code = code;
    this.list = list;
    this.blockquote = blockquote;
    this.header = header;
    this.align = align;
    this.direction = direction;
    this.indent = indent;
    this.table = table;
    this.mentions = mentions;
    this.mention = mention;
    this.target = target;
    this.rel = rel;
    this.renderAsBlock = renderAsBlock;
  }

  /// The raw attribute map, exactly as it appears in a Delta operation.
  final Map<String, dynamic> attrs = <String, dynamic>{};

  // ── Colour, font and size ────────────────────────────────────────────────

  /// Background (highlight) colour of the text, for example `#ffff00`.
  String? get background => attrs['background'];
  set background(String? v) =>
      v == null ? attrs.remove('background') : attrs['background'] = v;

  /// Text colour, for example `#ff0000`.
  String? get color => attrs['color'];
  set color(String? v) =>
      v == null ? attrs.remove('color') : attrs['color'] = v;

  /// Font family name.
  String? get font => attrs['font'];
  set font(String? v) => v == null ? attrs.remove('font') : attrs['font'] = v;

  /// Font size, either a named size (`small`, `large`, `huge`) or a number.
  ///
  /// Editors sometimes store a numeric size as a [num]; it is always returned
  /// here as a [String].
  String? get size => _getSizeAsString('size');
  set size(String? v) => v == null ? attrs.remove('size') : attrs['size'] = v;

  /// Width of an embedded element, such as `100px` or `50%`. Like [size], a
  /// numeric value is returned as a [String].
  String? get width => _getSizeAsString('width');
  set width(String? v) =>
      v == null ? attrs.remove('width') : attrs['width'] = v;

  /// Reads [attrName] and normalises numbers to strings.
  String? _getSizeAsString(String attrName) {
    final dynamic size = attrs[attrName];
    return size is! String? ? size.toString() : size;
  }

  // ── Inline formatting ────────────────────────────────────────────────────

  /// Hyperlink target URL.
  String? get link => attrs['link'];
  set link(String? v) => v == null ? attrs.remove('link') : attrs['link'] = v;

  /// Bold text.
  bool? get bold => attrs['bold'];
  set bold(bool? v) => v == null ? attrs.remove('bold') : attrs['bold'] = v;

  /// Italic text.
  bool? get italic => attrs['italic'];
  set italic(bool? v) =>
      v == null ? attrs.remove('italic') : attrs['italic'] = v;

  /// Underlined text.
  bool? get underline => attrs['underline'];
  set underline(bool? v) =>
      v == null ? attrs.remove('underline') : attrs['underline'] = v;

  /// Struck-through text.
  bool? get strike => attrs['strike'];
  set strike(bool? v) =>
      v == null ? attrs.remove('strike') : attrs['strike'] = v;

  /// Reads [attrName] and maps its stored string back to the matching enum
  /// in [values]. Returns `null` when the attribute is missing or unknown.
  T? _getEnum<T extends TbytesEnumValueType>(List<T> values, String attrName) {
    final dynamic v = attrs[attrName];
    if (v == null) return null;
    return values.firstWhereOrNull((T t) => t.value == v);
  }

  /// Subscript or superscript.
  TbytesScriptType? get script => _getEnum(TbytesScriptType.values, 'script');
  set script(TbytesScriptType? v) =>
      v == null ? attrs.remove('script') : attrs['script'] = v.value;

  /// Inline code span.
  bool? get code => attrs['code'];
  set code(bool? v) => v == null ? attrs.remove('code') : attrs['code'] = v;

  // ── Block formatting ─────────────────────────────────────────────────────

  /// List type of the line.
  TbytesListType? get list => _getEnum(TbytesListType.values, 'list');
  set list(TbytesListType? v) =>
      v == null ? attrs.remove('list') : attrs['list'] = v.value;

  /// Block quote line.
  bool? get blockquote => attrs['blockquote'];
  set blockquote(bool? v) =>
      v == null ? attrs.remove('blockquote') : attrs['blockquote'] = v;

  /// Reads [attrName] as a number, or `null` when it is not set.
  num? _getNumber(String attrName) {
    final dynamic v = attrs[attrName];
    if (v == null) return null;
    return tbytesAsNumber(v);
  }

  /// Heading level, `1` (largest) to `6` (smallest).
  num? get header => _getNumber('header');
  set header(num? v) =>
      v == null ? attrs.remove('header') : attrs['header'] = v;

  /// Paragraph alignment.
  TbytesAlignType? get align => _getEnum(TbytesAlignType.values, 'align');
  set align(TbytesAlignType? v) =>
      v == null ? attrs.remove('align') : attrs['align'] = v.value;

  /// Writing direction.
  TbytesDirectionType? get direction =>
      _getEnum(TbytesDirectionType.values, 'direction');
  set direction(TbytesDirectionType? v) =>
      v == null ? attrs.remove('direction') : attrs['direction'] = v.value;

  /// Indentation level of the line (`0` = none).
  num? get indent => _getNumber('indent');
  set indent(num? v) =>
      v == null ? attrs.remove('indent') : attrs['indent'] = v;

  /// Identifier of the table row this line belongs to.
  String? get table => attrs['table'];
  set table(String? v) =>
      v == null ? attrs.remove('table') : attrs['table'] = v;

  // ── Mentions and links ───────────────────────────────────────────────────

  /// Marks the text as containing a mention; goes together with [mention].
  bool? get mentions => attrs['mentions'];
  set mentions(bool? v) =>
      v == null ? attrs.remove('mentions') : attrs['mentions'] = v;

  /// The mention data. The getter returns a copy built from the stored map.
  TbytesMention? get mention {
    final Map<String, String?>? mentionAttrs =
        attrs['mention'] as Map<String, String?>?;
    if (mentionAttrs == null) return null;
    return TbytesMention()..attrs.addAll(mentionAttrs);
  }

  set mention(TbytesMention? v) =>
      v == null ? attrs.remove('mention') : attrs['mention'] = v.attrs;

  /// `target` of a link, such as `_blank`.
  String? get target => attrs['target'];
  set target(String? v) =>
      v == null ? attrs.remove('target') : attrs['target'] = v;

  /// `rel` of a link, such as `noopener noreferrer`.
  String? get rel => attrs['rel'];
  set rel(String? v) => v == null ? attrs.remove('rel') : attrs['rel'] = v;

  /// For custom embeds: whether the embed should be rendered as a block
  /// rather than inline.
  bool? get renderAsBlock => attrs['renderAsBlock'];
  set renderAsBlock(bool? v) =>
      v == null ? attrs.remove('renderAsBlock') : attrs['renderAsBlock'] = v;

  // ── Raw access, equality ─────────────────────────────────────────────────

  /// Reads a raw attribute by its Delta key, including custom keys that have
  /// no typed accessor.
  dynamic operator [](String key) => attrs[key];

  /// Writes a raw attribute by its Delta key.
  void operator []=(String key, dynamic value) {
    attrs[key] = value;
  }

  /// Two attribute sets are equal when their maps are deeply equal.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TbytesOpAttributes &&
          runtimeType == other.runtimeType &&
          const DeepCollectionEquality().equals(attrs, other.attrs);

  @override
  int get hashCode => const DeepCollectionEquality().hash(attrs);

  @override
  String toString() => attrs.toString();
}

// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.
//
// Portions of the enum design are adapted from `vsc_quill_delta_to_html`
// (MIT, Visual Systems Corporation). See THIRD_PARTY_NOTICES.md.

/// Common contract of the string-valued enums used for Quill attributes.
///
/// Quill stores most formatting as plain strings in a Delta operation's
/// `attributes` map (for example `{'list': 'ordered'}`). Each enum below pairs
/// a Dart identifier with the exact string Quill expects, exposed as
/// [value], so a value can be converted in either direction without a
/// hand-written `switch`.
abstract class TbytesEnumValueType {
  /// The exact string Quill uses for this value in a Delta attribute map.
  String get value;
}

/// List formats Quill can attach to a line (the `list` attribute).
enum TbytesListType implements TbytesEnumValueType {
  /// Numbered list item (`<ol><li>`).
  ordered('ordered'),

  /// Bulleted list item (`<ul><li>`).
  bullet('bullet'),

  /// Checklist item that is ticked (`<li data-checked="true">`).
  checked('checked'),

  /// Checklist item that is not ticked (`<li data-checked="false">`).
  unchecked('unchecked');

  const TbytesListType(this.value);

  @override
  final String value;
}

/// Subscript and superscript formats (the `script` attribute).
enum TbytesScriptType implements TbytesEnumValueType {
  /// Text lowered below the baseline (`<sub>`).
  subscript('sub'),

  /// Text raised above the baseline (`<sup>`).
  superscript('super');

  const TbytesScriptType(this.value);

  @override
  final String value;
}

/// Writing direction of a line (the `direction` attribute).
enum TbytesDirectionType implements TbytesEnumValueType {
  /// Right-to-left, for example Arabic or Hebrew.
  rtl('rtl'),

  /// Left-to-right, for example English.
  ltr('ltr');

  const TbytesDirectionType(this.value);

  @override
  final String value;
}

/// Paragraph alignment (the `align` attribute).
enum TbytesAlignType implements TbytesEnumValueType {
  /// Align to the left edge.
  left('left'),

  /// Centre the line.
  center('center'),

  /// Align to the right edge.
  right('right'),

  /// Stretch the line to both edges.
  justify('justify');

  const TbytesAlignType(this.value);

  @override
  final String value;
}

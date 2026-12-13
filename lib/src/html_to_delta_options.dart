// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.

/// Settings for `TbytesHtmlToDeltaConverter`.
///
/// The defaults match the HTML that Quill itself produces, so you only need to
/// pass options when your HTML uses different tag names or a different CSS
/// class prefix.
///
/// ```dart
/// final TbytesHtmlToDeltaOptions options = TbytesHtmlToDeltaOptions(
///   classPrefix: 'editor', // read class="editor-size-large"
/// );
/// ```
class TbytesHtmlToDeltaOptions {
  /// Creates converter settings. Every argument is optional.
  TbytesHtmlToDeltaOptions({
    this.classPrefix = 'ql',
    this.orderedListTag = 'ol',
    this.bulletListTag = 'ul',
    this.paragraphTag = 'p',
    this.listItemTag = 'li',
  });

  /// Prefix of the CSS classes that carry formatting, such as
  /// `ql-size-large` or `ql-align-center`. Defaults to `ql` (Quill's own).
  final String classPrefix;

  /// Tag name that marks an ordered (numbered) list. Defaults to `ol`.
  final String orderedListTag;

  /// Tag name that marks a bullet list. Defaults to `ul`.
  final String bulletListTag;

  /// Tag name that marks a paragraph. Defaults to `p`.
  final String paragraphTag;

  /// Tag name that marks a list item. Defaults to `li`.
  final String listItemTag;
}

// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.
//
// Adapted from `vsc_quill_delta_to_html` (MIT, Visual Systems Corporation).
// See THIRD_PARTY_NOTICES.md.

import 'tbytes_attribute_sanitizer_options.dart';

/// Validates and escapes link values (`href`, avatar and end-point URLs).
class TbytesLinkSanitizer {
  /// Returns a safe version of [link].
  ///
  /// If [TbytesOpAttributeSanitizerOptions.urlSanitizer] is set and returns a
  /// value, that value wins. Otherwise the link is checked against the allowed
  /// schemes by [TbytesUrlUtils.sanitize] and HTML-escaped.
  static String sanitize(
    String link,
    TbytesOpAttributeSanitizerOptions options,
  ) {
    return options.urlSanitizer?.call(link) ??
        tbytesEncodeLink(TbytesUrlUtils.sanitize(link));
  }
}

/// URL safety helpers.
class TbytesUrlUtils {
  /// Allowed link prefixes: web, file, mail and phone schemes, in-page
  /// anchors (`#`), root-relative paths (`/`) and inline images.
  static final RegExp _allowList = RegExp(
    r'^((https?|s?ftp|file|blob|mailto|tel):|#|/|data:image/)',
  );

  /// Strips leading whitespace from [str] and returns it unchanged when it
  /// starts with an allowed scheme.
  ///
  /// Any other value (for example `javascript:alert(1)`) is prefixed with
  /// `unsafe:` so that it can never be executed when rendered as a link.
  static String sanitize(String str) {
    final String val = str.replaceAll(RegExp(r'^\s*', multiLine: true), '');
    if (_allowList.hasMatch(val)) {
      return val;
    }
    return 'unsafe:$val';
  }
}

/// Escapes the characters of [str] that are significant in HTML attributes
/// (`<`, `>`, `"` and `'`). A forward slash is left as is.
String tbytesEncodeLink(String str) {
  return const TbytesHtmlEscape(
    TbytesHtmlEscapeMode(
      escapeApos: true,
      escapeLtGt: true,
      escapeQuot: true,
      escapeSlash: false,
    ),
  ).convert(str);
}

/// Selects which characters [TbytesHtmlEscape] replaces with entities.
class TbytesHtmlEscapeMode {
  /// Creates an escape mode; every flag is required so the intent is explicit.
  const TbytesHtmlEscapeMode({
    required this.escapeApos,
    required this.escapeLtGt,
    required this.escapeQuot,
    required this.escapeSlash,
  });

  /// Replace `'` with `&#x27;`.
  final bool escapeApos;

  /// Replace `<` with `&lt;` and `>` with `&gt;`.
  final bool escapeLtGt;

  /// Replace `"` with `&quot;`.
  final bool escapeQuot;

  /// Replace `/` with `&#x2F;`.
  final bool escapeSlash;
}

/// Escapes text for safe use inside HTML according to a
/// [TbytesHtmlEscapeMode].
class TbytesHtmlEscape {
  /// Creates an escaper that applies [mode].
  const TbytesHtmlEscape(this.mode);

  /// The set of characters this instance replaces.
  final TbytesHtmlEscapeMode mode;

  /// Returns [str] with the characters selected by [mode] replaced by their
  /// HTML entities.
  String convert(String str) {
    String result = str;
    if (mode.escapeLtGt) {
      result = result.replaceAll('<', '&lt;').replaceAll('>', '&gt;');
    }
    if (mode.escapeQuot) {
      result = result.replaceAll('"', '&quot;');
    }
    if (mode.escapeApos) {
      result = result.replaceAll("'", '&#x27;');
    }
    if (mode.escapeSlash) {
      result = result.replaceAll('/', '&#x2F;');
    }
    return result;
  }
}

// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.
//
// Adapted from `vsc_quill_delta_to_html` (MIT, Visual Systems Corporation).
// See THIRD_PARTY_NOTICES.md.

/// Signature of a custom URL sanitizer.
///
/// Receives a raw URL taken from the document and returns the URL that should
/// be kept. Return `null` to fall back to the built-in sanitizing rules.
typedef TbytesUrlSanitizer = String? Function(String url);

/// Settings that control how attributes are validated and cleaned.
///
/// Used by `TbytesOpAttributeSanitizer`, `TbytesMentionSanitizer` and
/// `TbytesLinkSanitizer`.
class TbytesOpAttributeSanitizerOptions {
  /// Creates sanitizer settings. All arguments are optional.
  TbytesOpAttributeSanitizerOptions({
    this.urlSanitizer,
    this.allow8DigitHexColors = false,
  });

  /// Optional hook that replaces the default URL sanitizing.
  ///
  /// When it returns a non-null string, that string is used as-is.
  TbytesUrlSanitizer? urlSanitizer;

  /// Whether `#AARRGGBB` colours are accepted.
  ///
  /// Some editors (notably Flutter Quill) emit 8-digit hex colours with the
  /// alpha channel first. When this is `true` the value is rewritten to the
  /// web-style `#RRGGBBAA`; when `false` (the default) the colour is dropped.
  bool allow8DigitHexColors;
}

// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.
//
// `tbytesIsTruthy` is adapted from `vsc_quill_delta_to_html` (MIT, Visual
// Systems Corporation). See THIRD_PARTY_NOTICES.md.

/// Small helpers shared by the converter and the sanitizers.
library;

/// HTML tags that start a new block (line) in the resulting Delta.
///
/// Both the element processor (which tracks nesting) and the block processor
/// (which emits the trailing newline for each block) must agree on this list,
/// so it lives in one place.
const Set<String> tbytesBlockTags = <String>{
  'p',
  'div',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'blockquote',
  'pre',
  'ul',
  'ol',
  'li',
  'table',
  'tbody',
  'tr',
  'td',
  'th',
};

/// JavaScript-style truthiness check.
///
/// The Quill sanitizing rules were written for JavaScript, where an attribute
/// counts as "set" unless it is falsy. This mirrors that rule so the Dart port
/// behaves identically. A value is **not** truthy when it is:
///
/// * `null`
/// * an empty [String]
/// * the [bool] `false`
/// * the number `0` (or `-0`), or `NaN`
///
/// See https://developer.mozilla.org/en-US/docs/Glossary/Falsy.
bool tbytesIsTruthy(dynamic v) =>
    v != null &&
    (v is! String || v.isNotEmpty) &&
    (v is! bool || v) &&
    (v is! num || (v != 0 && v != -0 && !v.isNaN));

/// Converts a loosely-typed attribute value to a [num].
///
/// * `null` becomes `0`.
/// * A [num] is returned unchanged.
/// * Anything else is parsed from its string form; text that is not a number
///   becomes [double.nan] so callers can detect it with [num.isNaN].
num tbytesAsNumber(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v;
  return num.tryParse(v.toString()) ?? double.nan;
}

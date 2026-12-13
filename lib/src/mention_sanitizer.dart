// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.
//
// Adapted from `vsc_quill_delta_to_html` (MIT, Visual Systems Corporation).
// See THIRD_PARTY_NOTICES.md.

import 'link_sanitizer.dart';
import 'mention.dart';
import 'tbytes_attribute_sanitizer_options.dart';
import 'value_helpers.dart';

/// Validates a [TbytesMention] and returns a cleaned copy.
class TbytesMentionSanitizer {
  /// Returns a new mention that contains only the valid properties of
  /// [dirtyObj].
  ///
  /// Properties that fail validation are silently dropped. URLs (`avatar` and
  /// `end-point`) go through [TbytesLinkSanitizer]. The input is not modified.
  static TbytesMention sanitize(
    TbytesMention dirtyObj,
    TbytesOpAttributeSanitizerOptions sanitizeOptions,
  ) {
    final TbytesMention cleanObj = TbytesMention();

    if (tbytesIsTruthy(dirtyObj.class_) &&
        TbytesMentionSanitizer.isValidClass(dirtyObj.class_!)) {
      cleanObj.class_ = dirtyObj.class_;
    }

    if (tbytesIsTruthy(dirtyObj.id) &&
        TbytesMentionSanitizer.isValidId(dirtyObj.id!)) {
      cleanObj.id = dirtyObj.id;
    }

    if (TbytesMentionSanitizer.isValidTarget(dirtyObj.target.toString())) {
      cleanObj.target = dirtyObj.target;
    }

    if (tbytesIsTruthy(dirtyObj.avatar)) {
      cleanObj.avatar = TbytesLinkSanitizer.sanitize(
        dirtyObj.avatar.toString(),
        sanitizeOptions,
      );
    }

    if (tbytesIsTruthy(dirtyObj.endPoint)) {
      cleanObj.endPoint = TbytesLinkSanitizer.sanitize(
        dirtyObj.endPoint.toString(),
        sanitizeOptions,
      );
    }

    if (tbytesIsTruthy(dirtyObj.slug)) {
      cleanObj.slug = dirtyObj.slug.toString();
    }

    return cleanObj;
  }

  /// Whether [classAttr] is 1–500 letters, digits, `_` or `-`.
  static bool isValidClass(String classAttr) {
    return RegExp(
      r'^[a-zA-Z0-9_\-]{1,500}$',
      caseSensitive: false,
    ).hasMatch(classAttr);
  }

  /// Whether [idAttr] is 1–500 letters, digits, `_`, `-`, `:` or `.`.
  static bool isValidId(String idAttr) {
    return RegExp(
      r'^[a-zA-Z0-9_\-:.]{1,500}$',
      caseSensitive: false,
    ).hasMatch(idAttr);
  }

  /// Whether [target] is one of the standard link targets: `_self`, `_blank`,
  /// `_parent` or `_top`.
  static bool isValidTarget(String target) {
    return const <String>['_self', '_blank', '_parent', '_top']
        .contains(target);
  }
}

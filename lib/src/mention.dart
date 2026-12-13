// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.
//
// Adapted from `vsc_quill_delta_to_html` (MIT, Visual Systems Corporation).
// See THIRD_PARTY_NOTICES.md.

import 'package:collection/collection.dart';

/// An `@mention` embedded in rich text.
///
/// A mention is stored as a small map of string properties (see [attrs]) and
/// travels inside a Delta operation under the `mention` attribute. The typed
/// getters and setters below are convenience accessors over that map.
class TbytesMention {
  /// Creates an empty mention. Fill it in through the setters or [attrs].
  TbytesMention();

  /// Raw properties of the mention, keyed by their Delta attribute name.
  final Map<String, String?> attrs = <String, String?>{};

  /// Display name of the mentioned entity.
  String? get name => attrs['name'];
  set name(String? v) => attrs['name'] = v;

  /// Link target, such as `_blank`.
  String? get target => attrs['target'];
  set target(String? v) => attrs['target'] = v;

  /// Last path segment of the mention link; usually a user or entity slug.
  String? get slug => attrs['slug'];
  set slug(String? v) => attrs['slug'] = v;

  /// CSS class of the mention element. Named `class_` because `class` is a
  /// reserved word in Dart.
  String? get class_ => attrs['class'];
  set class_(String? v) => attrs['class'] = v;

  /// URL of the mentioned entity's avatar image.
  String? get avatar => attrs['avatar'];
  set avatar(String? v) => attrs['avatar'] = v;

  /// Unique identifier of the mentioned entity.
  String? get id => attrs['id'];
  set id(String? v) => attrs['id'] = v;

  /// Base URL the [slug] is appended to when building the mention link.
  /// Stored as `end-point` in the attribute map.
  String? get endPoint => attrs['end-point'];
  set endPoint(String? v) => attrs['end-point'] = v;

  /// Two mentions are equal when all of their properties are equal.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TbytesMention &&
          runtimeType == other.runtimeType &&
          const MapEquality<dynamic, dynamic>().equals(attrs, other.attrs);

  @override
  int get hashCode => const MapEquality<dynamic, dynamic>().hash(attrs);

  @override
  String toString() => attrs.toString();
}

// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.

import 'tbytes_attributes.dart';

/// Collects Delta operations while the HTML tree is being walked.
///
/// A Delta is a list of `{'insert': ..., 'attributes': {...}}` maps. This
/// builder appends to that list and keeps it tidy: neighbouring text runs with
/// identical formatting are merged into one operation, and [build] guarantees
/// the document ends with a newline, which Quill requires.
class TbytesDeltaBuilder {
  final List<Map<String, dynamic>> _ops = <Map<String, dynamic>>[];

  /// The most recently added operation; used to merge adjacent text runs.
  Map<String, dynamic>? _lastOp;

  /// Appends [text] formatted with [attributes].
  ///
  /// If the previous operation is also text with exactly the same attributes,
  /// [text] is appended to it instead of creating a new operation. Empty text
  /// is ignored.
  void addText(String text, TbytesOpAttributes attributes) {
    if (text.isEmpty) return;

    if (_lastOp != null &&
        _lastOp!['insert'] is String &&
        _areAttributesEqual(_lastOp!['attributes'], attributes)) {
      _lastOp!['insert'] = (_lastOp!['insert'] as String) + text;
      return;
    }

    final Map<String, dynamic> op = <String, dynamic>{'insert': text};

    if (attributes.attrs.isNotEmpty) {
      op['attributes'] = _attributesToMap(attributes);
    }

    _ops.add(op);
    _lastOp = op;
  }

  /// Appends a newline.
  ///
  /// In Quill the attributes of a newline describe the **whole line** that it
  /// ends (heading level, list type, alignment and so on), which is why block
  /// elements pass their attributes here.
  void addNewline(TbytesOpAttributes attributes) {
    addText('\n', attributes);
  }

  /// Appends an embed such as an image, a video or a formula.
  ///
  /// [type] is the embed kind (`image`, `video`, `formula`), [value] is its
  /// payload (a URL, or the formula source). An embed is never merged with
  /// its neighbours.
  void addEmbed(String type, String value, TbytesOpAttributes attributes) {
    final Map<String, dynamic> op = <String, dynamic>{
      'insert': <String, String>{type: value},
    };

    if (attributes.attrs.isNotEmpty) {
      op['attributes'] = _attributesToMap(attributes);
    }

    _ops.add(op);
    _lastOp = op;
  }

  /// Returns the finished list of operations.
  ///
  /// Quill requires a document to end with `\n`. If the last operation is text
  /// without one it is appended; if the last operation is an embed a separate
  /// newline operation is added. An empty builder returns `[{'insert': '\n'}]`.
  List<Map<String, dynamic>> build() {
    if (_ops.isEmpty) {
      return <Map<String, dynamic>>[
        <String, dynamic>{'insert': '\n'},
      ];
    }

    final List<Map<String, dynamic>> result =
        List<Map<String, dynamic>>.from(_ops);
    final Map<String, dynamic> lastOp = result.last;
    final dynamic lastInsert = lastOp['insert'];

    if (lastInsert is String) {
      if (!lastInsert.endsWith('\n')) {
        lastOp['insert'] = '$lastInsert\n';
      }
    } else {
      result.add(<String, dynamic>{'insert': '\n'});
    }

    return result;
  }

  /// Whether the attribute map stored on an operation ([attrs1], may be
  /// `null`) holds exactly the same entries as [attrs2].
  bool _areAttributesEqual(
    Map<String, dynamic>? attrs1,
    TbytesOpAttributes attrs2,
  ) {
    if (attrs1 == null && attrs2.attrs.isEmpty) return true;
    if (attrs1 == null || attrs2.attrs.isEmpty) return false;

    if (attrs1.length != attrs2.attrs.length) return false;

    for (final MapEntry<String, dynamic> entry in attrs2.attrs.entries) {
      if (attrs1[entry.key] != entry.value) return false;
    }

    return true;
  }

  /// Copies [attributes] into a plain map for the Delta.
  ///
  /// Enum values are written as their Quill string (`TbytesListType.ordered`
  /// becomes `'ordered'`), falling back to the enum's name.
  Map<String, dynamic> _attributesToMap(TbytesOpAttributes attributes) {
    final Map<String, dynamic> map = <String, dynamic>{};

    for (final MapEntry<String, dynamic> entry in attributes.attrs.entries) {
      final String key = entry.key;
      final dynamic value = entry.value;

      if (value is Enum) {
        try {
          final dynamic valueProperty = (value as dynamic).value;
          if (valueProperty != null) {
            map[key] = valueProperty;
          } else {
            map[key] = value.toString().split('.').last;
          }
        } catch (_) {
          map[key] = value.toString().split('.').last;
        }
      } else {
        map[key] = value;
      }
    }

    return map;
  }
}

// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.

import 'dart:convert';

import 'package:html/dom.dart' as html_dom;
import 'package:html/parser.dart' as html_parser;

import 'block_processors.dart';
import 'delta_builder.dart';
import 'html_element_processor.dart';
import 'html_to_delta_options.dart';
import 'tbytes_attributes.dart';

/// Converts an HTML string into a Quill Delta.
///
/// This is the reverse of Quill's "Delta to HTML" conversion. The result is a
/// list of Delta operations in JSON form (`List<Map<String, dynamic>>`), which
/// you can pass straight to a Quill editor, for example
/// `Document.fromJson(converter.convert())` in `flutter_quill`.
///
/// ```dart
/// final TbytesHtmlToDeltaConverter converter = TbytesHtmlToDeltaConverter(
///   '<p>Hello <strong>world</strong></p>',
/// );
/// print(converter.convert());
/// // [{insert: Hello }, {insert: world, attributes: {bold: true}}, {insert: \n}]
/// ```
///
/// The converter is pure Dart (no Flutter dependency) and each instance is
/// meant to convert the one HTML string it was created with.
class TbytesHtmlToDeltaConverter {
  /// Creates a converter for [html].
  ///
  /// Pass [options] to change the CSS class prefix or the list / paragraph tag
  /// names; see [TbytesHtmlToDeltaOptions] for the defaults.
  TbytesHtmlToDeltaConverter(this.html, [TbytesHtmlToDeltaOptions? options]) {
    _options = options ?? TbytesHtmlToDeltaOptions();
  }

  /// The HTML source to convert.
  final String html;

  late TbytesHtmlToDeltaOptions _options;

  /// Converts [html] to a list of Delta operations.
  ///
  /// The returned list always ends with a newline, as Quill requires:
  ///
  /// * Blank or whitespace-only input returns `[{'insert': '\n'}]`.
  /// * A document that ends with an image, video or formula gets a trailing
  ///   `{'insert': '\n'}` operation.
  ///
  /// Never throws for malformed HTML; the `html` parser repairs it the same
  /// way a browser would.
  List<Map<String, dynamic>> convert() {
    if (html.trim().isEmpty) {
      return <Map<String, dynamic>>[
        <String, dynamic>{'insert': '\n'},
      ];
    }

    final html_dom.Document document = html_parser.parse(html);
    final html_dom.Element? body = document.body ?? document.documentElement;

    if (body == null) {
      return <Map<String, dynamic>>[];
    }

    final TbytesHtmlElementProcessor processor = TbytesHtmlElementProcessor(
      _options,
    );
    final TbytesDeltaBuilder deltaBuilder = TbytesDeltaBuilder();
    final TbytesBlockProcessor blockProcessors = TbytesBlockProcessor(
      _options,
      processor,
      deltaBuilder,
    );

    _processNode(body, processor, deltaBuilder, blockProcessors);

    return deltaBuilder.build();
  }

  /// Same as [convert], but returns the Delta as a JSON string, ready to be
  /// stored or sent over the network.
  String convertToJson() => jsonEncode(convert());

  /// Converts one node of the tree: text is added as is, block elements are
  /// delegated to [blockProcessors], images / videos / line breaks become
  /// embeds or newlines, and any other element is entered so that its
  /// formatting applies to its children.
  void _processNode(
    html_dom.Node node,
    TbytesHtmlElementProcessor processor,
    TbytesDeltaBuilder deltaBuilder,
    TbytesBlockProcessor blockProcessors,
  ) {
    if (node is html_dom.Text) {
      final String text = node.text;
      if (text.isNotEmpty) {
        deltaBuilder.addText(text, processor.currentAttributes);
      }
    } else if (node is html_dom.Element) {
      final String tag = node.localName?.toLowerCase() ?? '';

      if (blockProcessors.canProcess(tag)) {
        blockProcessors.process(node, tag);
        return;
      }

      if (tag == 'img') {
        _processEmbed('image', node, processor, deltaBuilder);
        return;
      } else if (tag == 'iframe' || tag == 'video') {
        _processEmbed('video', node, processor, deltaBuilder);
        return;
      }

      if (tag == 'br') {
        deltaBuilder.addNewline(processor.currentAttributes);
        return;
      }

      processor.enterElement(node);
      for (final html_dom.Node child in node.nodes) {
        _processNode(child, processor, deltaBuilder, blockProcessors);
      }
      processor.exitElement(node);
    }
  }

  /// Adds an embed of kind [type] using the element's `src` attribute.
  ///
  /// Elements without a `src` are skipped. The element's own formatting
  /// (for example a `width` style) is attached to the embed.
  void _processEmbed(
    String type,
    html_dom.Element element,
    TbytesHtmlElementProcessor processor,
    TbytesDeltaBuilder deltaBuilder,
  ) {
    final String? src = element.attributes['src'];
    if (src == null || src.isEmpty) return;

    processor.enterElement(element);
    final TbytesOpAttributes attrs = processor.currentAttributes;
    processor.exitElement(element);

    deltaBuilder.addEmbed(type, src, attrs);
  }
}

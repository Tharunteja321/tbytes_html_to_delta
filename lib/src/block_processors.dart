// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.

import 'package:html/dom.dart' as html_dom;

import 'delta_builder.dart';
import 'html_element_processor.dart';
import 'html_to_delta_options.dart';
import 'mention.dart';
import 'tbytes_attributes.dart';
import 'value_helpers.dart';
import 'value_types.dart';

/// Converts block-level HTML elements (paragraphs, headings, lists, quotes,
/// code blocks and tables) into Delta operations.
///
/// In a Delta, a "block" is a line, and the line is ended by a `\n` whose
/// attributes describe the block (heading level, list type, ...). For each
/// block element this class therefore emits the text of its children and then
/// a newline carrying the block's attributes.
class TbytesBlockProcessor {
  /// Creates a block processor.
  ///
  /// [options] supplies the configurable tag names, [processor] provides the
  /// merged attributes for each element, and every operation is appended to
  /// [deltaBuilder].
  TbytesBlockProcessor(this.options, this.processor, this.deltaBuilder);

  /// Converter settings (tag names for lists).
  final TbytesHtmlToDeltaOptions options;

  /// Supplies the attributes in force at the current element.
  final TbytesHtmlElementProcessor processor;

  /// Receives the generated operations.
  final TbytesDeltaBuilder deltaBuilder;

  /// Whether [tag] is a block element handled by this class.
  bool canProcess(String tag) => tbytesBlockTags.contains(tag);

  /// Converts [element] (whose lower-case tag name is [tag]) and its
  /// descendants into Delta operations.
  void process(html_dom.Element element, String tag) {
    switch (tag) {
      case 'p':
      case 'div':
        _processParagraph(element);
        break;
      case 'h1':
      case 'h2':
      case 'h3':
      case 'h4':
      case 'h5':
      case 'h6':
        _processHeader(element);
        break;
      case 'blockquote':
        _processBlockquote(element);
        break;
      case 'pre':
        _processCodeBlock(element);
        break;
      case 'ul':
      case 'ol':
        _processList(element);
        break;
      case 'li':
        _processListItem(element);
        break;
      case 'table':
      case 'tbody':
        // Containers only: the rows and cells do the real work.
        _processChildren(element);
        break;
      case 'tr':
        _processTableRow(element);
        break;
      case 'td':
      case 'th':
        _processTableCell(element);
        break;
      default:
        _processChildren(element);
    }
  }

  /// Handles `<p>` and `<div>`: the children followed by a newline.
  /// An empty paragraph still produces a (plain) newline so that blank lines
  /// are preserved.
  void _processParagraph(html_dom.Element element) {
    processor.enterElement(element);
    final TbytesOpAttributes blockAttrs = processor.currentAttributes;

    final bool hasContent = _processChildren(element);

    if (hasContent) {
      deltaBuilder.addNewline(blockAttrs);
    } else {
      deltaBuilder.addNewline(TbytesOpAttributes());
    }

    processor.exitElement(element);
  }

  /// Handles `<h1>`–`<h6>`: the children followed by a newline that carries
  /// the heading level.
  void _processHeader(html_dom.Element element) {
    processor.enterElement(element);
    final TbytesOpAttributes blockAttrs = processor.currentAttributes;

    _processChildren(element);
    deltaBuilder.addNewline(blockAttrs);

    processor.exitElement(element);
  }

  /// Handles `<blockquote>`.
  void _processBlockquote(html_dom.Element element) {
    processor.enterElement(element);
    final TbytesOpAttributes blockAttrs = processor.currentAttributes;

    _processChildren(element);
    deltaBuilder.addNewline(blockAttrs);

    processor.exitElement(element);
  }

  /// Handles `<pre>`: all nested text is flattened into one code block, so
  /// inline tags inside the block do not add formatting.
  void _processCodeBlock(html_dom.Element element) {
    processor.enterElement(element);
    final TbytesOpAttributes blockAttrs = processor.currentAttributes;

    final String codeText = _extractTextContent(element);
    if (codeText.isNotEmpty) {
      deltaBuilder.addText(codeText, blockAttrs);
      deltaBuilder.addNewline(blockAttrs);
    }

    processor.exitElement(element);
  }

  /// Handles `<ul>` / `<ol>`. A list has no line of its own; each `<li>`
  /// child becomes one line.
  void _processList(html_dom.Element element) {
    _processChildren(element);
  }

  /// Handles `<li>`: works out whether the item is ordered, bullet or a
  /// checklist entry, emits its content and then a newline carrying the list
  /// type.
  ///
  /// * `data-checked="true"` / `"false"` makes it a checklist item.
  /// * Otherwise the parent decides: [TbytesHtmlToDeltaOptions.orderedListTag]
  ///   (or `ol`) means ordered, anything else means bullet.
  /// * A nested list inside the item is emitted after the item's own text, so
  ///   the nested items follow their parent.
  void _processListItem(html_dom.Element element) {
    processor.enterElement(element);
    final TbytesOpAttributes blockAttrs = processor.currentAttributes;

    final String? dataChecked = element.attributes['data-checked'];
    if (dataChecked == 'true') {
      blockAttrs.list = TbytesListType.checked;
    } else if (dataChecked == 'false') {
      blockAttrs.list = TbytesListType.unchecked;
    }

    final html_dom.Element? parent = element.parent;
    if (parent != null) {
      final String parentTag = parent.localName?.toLowerCase() ?? '';
      if (parentTag == options.orderedListTag || parentTag == 'ol') {
        blockAttrs.list = TbytesListType.ordered;
      } else if (parentTag == options.bulletListTag ||
          parentTag == 'ul' ||
          blockAttrs.list == null) {
        if (blockAttrs.list != TbytesListType.checked &&
            blockAttrs.list != TbytesListType.unchecked) {
          blockAttrs.list = TbytesListType.bullet;
        }
      }
    }

    final List<html_dom.Element> nestedLists = element.querySelectorAll(
      'ul, ol',
    );
    if (nestedLists.isNotEmpty) {
      // The item's own content first (everything except the nested lists)...
      for (final html_dom.Node child in element.nodes) {
        if (child is html_dom.Element) {
          final String childTag = child.localName?.toLowerCase() ?? '';
          if (childTag != 'ul' && childTag != 'ol') {
            _processNode(child);
          }
        } else if (child is html_dom.Text) {
          final String text = child.text;
          if (text.trim().isNotEmpty) {
            deltaBuilder.addText(text, processor.currentAttributes);
          }
        }
      }

      // ...then the nested lists.
      for (final html_dom.Element nestedList in nestedLists) {
        _processNode(nestedList);
      }
    } else {
      _processChildren(element);
    }

    deltaBuilder.addNewline(blockAttrs);
    processor.exitElement(element);
  }

  /// Handles `<tr>`: a row has no line of its own, its cells do.
  void _processTableRow(html_dom.Element element) {
    _processChildren(element);
  }

  /// Handles `<td>` / `<th>`: the cell content followed by a newline that
  /// carries the row identifier from the cell's `data-row` attribute.
  void _processTableCell(html_dom.Element element) {
    processor.enterElement(element);

    final String? dataRow = element.attributes['data-row'];
    if (dataRow != null) {
      processor.currentAttributes.table = dataRow;
    }

    final TbytesOpAttributes blockAttrs = processor.currentAttributes;

    _processChildren(element);
    deltaBuilder.addNewline(blockAttrs);

    processor.exitElement(element);
  }

  /// Converts every child of [element] and returns whether anything was
  /// written.
  ///
  /// Text nodes are added directly, nested block elements go back through
  /// [process], and everything else (inline elements, images, ...) goes
  /// through [_processNode].
  bool _processChildren(html_dom.Element element) {
    bool hasContent = false;
    for (final html_dom.Node child in element.nodes) {
      if (child is html_dom.Text) {
        final String text = child.text;
        if (text.isNotEmpty) {
          deltaBuilder.addText(text, processor.currentAttributes);
          hasContent = true;
        }
      } else if (child is html_dom.Element) {
        final String childTag = child.localName?.toLowerCase() ?? '';
        if (canProcess(childTag)) {
          process(child, childTag);
          hasContent = true;
        } else {
          hasContent = _processNode(child) || hasContent;
        }
      }
    }
    return hasContent;
  }

  /// Converts one non-block node and returns whether it produced output.
  ///
  /// Handles text, `<br>`, images, videos / iframes, formulas, mentions and
  /// ordinary inline elements (which are entered, their children processed,
  /// and then exited so their formatting applies to the children only).
  bool _processNode(html_dom.Node node) {
    if (node is html_dom.Text) {
      final String text = node.text;
      if (text.isNotEmpty) {
        deltaBuilder.addText(text, processor.currentAttributes);
        return true;
      }
      return false;
    } else if (node is html_dom.Element) {
      final String tag = node.localName?.toLowerCase() ?? '';

      if (tag == 'br') {
        deltaBuilder.addNewline(processor.currentAttributes);
        return true;
      }

      if (tag == 'img') {
        final String? src = node.attributes['src'];
        if (src != null && src.isNotEmpty) {
          processor.enterElement(node);
          deltaBuilder.addEmbed('image', src, processor.currentAttributes);
          processor.exitElement(node);
          return true;
        }
      } else if (tag == 'iframe' || tag == 'video') {
        final String? src = node.attributes['src'];
        if (src != null && src.isNotEmpty) {
          processor.enterElement(node);
          deltaBuilder.addEmbed('video', src, processor.currentAttributes);
          processor.exitElement(node);
          return true;
        }
      } else {
        // Quill formula: <span class="ql-formula">e=mc^2</span>
        final String? formula = processor.extractFormula(node);
        if (formula != null) {
          processor.enterElement(node);
          deltaBuilder.addEmbed(
            'formula',
            formula,
            processor.currentAttributes,
          );
          processor.exitElement(node);
          return true;
        }

        // Mention link: its visible text carries the mention attributes.
        final Map<String, dynamic>? mention = processor.extractMention(node);
        if (mention != null) {
          processor.enterElement(node);
          final TbytesOpAttributes attrs = processor.currentAttributes;
          attrs.mentions = true;
          attrs.mention = _createMentionFromMap(mention);
          final String text = _extractTextContent(node);
          if (text.isNotEmpty) {
            deltaBuilder.addText(text, attrs);
          }
          processor.exitElement(node);
          return true;
        }

        // Any other inline element: apply its formatting to its children.
        processor.enterElement(node);
        bool hasContent = false;
        for (final html_dom.Node child in node.nodes) {
          hasContent = _processNode(child) || hasContent;
        }
        processor.exitElement(node);
        return hasContent;
      }
    }
    return false;
  }

  /// Returns the concatenated text of [element] and all its descendants,
  /// ignoring every tag.
  String _extractTextContent(html_dom.Element element) {
    final StringBuffer buffer = StringBuffer();
    for (final html_dom.Node node in element.nodes) {
      if (node is html_dom.Text) {
        buffer.write(node.text);
      } else if (node is html_dom.Element) {
        buffer.write(_extractTextContent(node));
      }
    }
    return buffer.toString();
  }

  /// Builds a [TbytesMention] from the map returned by
  /// [TbytesHtmlElementProcessor.extractMention]. Only keys that are present
  /// are copied.
  TbytesMention _createMentionFromMap(Map<String, dynamic> map) {
    final TbytesMention mention = TbytesMention();
    if (map['class'] != null) mention.class_ = map['class'].toString();
    if (map['target'] != null) mention.target = map['target'].toString();
    if (map['slug'] != null) mention.slug = map['slug'].toString();
    if (map['end-point'] != null) {
      mention.endPoint = map['end-point'].toString();
    }
    if (map['id'] != null) mention.id = map['id'].toString();
    if (map['avatar'] != null) mention.avatar = map['avatar'].toString();
    if (map['name'] != null) mention.name = map['name'].toString();
    return mention;
  }
}

// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.

import 'dart:collection';

import 'package:html/dom.dart' as html_dom;

import 'html_to_delta_options.dart';
import 'tbytes_attributes.dart';
import 'value_helpers.dart';
import 'value_types.dart';

/// Works out the Delta attributes that apply to each HTML element.
///
/// While the converter walks the HTML tree it calls [enterElement] when it
/// steps into an element and [exitElement] when it leaves. In between,
/// [currentAttributes] always holds the **merged** formatting of the element
/// and all of its ancestors, so text inside `<b><i>hi</i></b>` is reported as
/// bold *and* italic.
///
/// Formatting is read from four places:
///
/// 1. the tag itself (`<strong>`, `<em>`, `<a href>`, `<h2>`, ...);
/// 2. legacy attributes (`<font color face size>`, `align`, `dir`);
/// 3. inline `style="..."` declarations;
/// 4. Quill CSS classes such as `ql-size-large` (see
///    [TbytesHtmlToDeltaOptions.classPrefix]).
class TbytesHtmlElementProcessor {
  /// Creates a processor that reads class names using [options].
  TbytesHtmlElementProcessor(this.options);

  /// Converter settings (class prefix and tag names).
  final TbytesHtmlToDeltaOptions options;

  /// Saved attribute sets of the ancestors, restored by [exitElement].
  final List<TbytesOpAttributes> _attributeStack = <TbytesOpAttributes>[];

  /// Names of the block elements currently open.
  final List<String> _blockStack = <String>[];

  TbytesOpAttributes _currentAttributes = TbytesOpAttributes();

  /// The merged attributes of the element being processed and its ancestors.
  TbytesOpAttributes get currentAttributes => _currentAttributes;

  /// Steps into [element]: reads its formatting and merges it on top of the
  /// attributes inherited from its ancestors.
  ///
  /// Every call must be paired with [exitElement].
  void enterElement(html_dom.Element element) {
    final String tag = element.localName?.toLowerCase() ?? '';
    final TbytesOpAttributes attrs = _parseAttributes(element);

    _attributeStack.add(_currentAttributes);
    _currentAttributes = _mergeAttributes(_currentAttributes, attrs);

    if (tbytesBlockTags.contains(tag)) {
      _blockStack.add(tag);
    }
  }

  /// Leaves [element] and restores the attributes that were active before the
  /// matching [enterElement] call.
  void exitElement(html_dom.Element element) {
    final String tag = element.localName?.toLowerCase() ?? '';

    if (tbytesBlockTags.contains(tag) && _blockStack.isNotEmpty) {
      _blockStack.removeLast();
    }

    if (_attributeStack.isNotEmpty) {
      _currentAttributes = _attributeStack.removeLast();
    }
  }

  /// Reads the formatting declared by [element] itself (not its ancestors).
  TbytesOpAttributes _parseAttributes(html_dom.Element element) {
    final TbytesOpAttributes attrs = TbytesOpAttributes();
    final String tag = element.localName?.toLowerCase() ?? '';
    final LinkedHashMap<Object, String> attributes = element.attributes;
    final Set<String> classes = _parseClasses(element.classes);

    // Inline formatting from the tag name.
    if (tag == 'strong' || tag == 'b') {
      attrs.bold = true;
    } else if (tag == 'em' || tag == 'i') {
      attrs.italic = true;
    } else if (tag == 'u') {
      attrs.underline = true;
    } else if (tag == 'ins') {
      attrs.underline = true; // <ins> is rendered underlined by browsers.
    } else if (tag == 's' || tag == 'strike' || tag == 'del') {
      attrs.strike = true;
    } else if (tag == 'code') {
      attrs.code = true;
    } else if (tag == 'sub') {
      attrs.script = TbytesScriptType.subscript;
    } else if (tag == 'sup') {
      attrs.script = TbytesScriptType.superscript;
    } else if (tag == 'a') {
      final String? href = attributes['href'];
      if (href != null && href.isNotEmpty) {
        attrs.link = href;
        final String? target = attributes['target'];
        if (target != null) {
          attrs.target = target;
        }
        final String? rel = attributes['rel'];
        if (rel != null) {
          attrs.rel = rel;
        }
      }
    }

    // Legacy <font color="..." face="..." size="..."> tag.
    if (tag == 'font') {
      final String? fontColor = attributes['color'];
      if (fontColor != null && fontColor.isNotEmpty) {
        attrs.color = _convertRgbToHex(fontColor);
      }

      final String? fontFace = attributes['face'];
      if (fontFace != null && fontFace.isNotEmpty) {
        attrs.font = _parseFontFamily(fontFace);
      }

      final String? fontSize = attributes['size'];
      if (fontSize != null && fontSize.isNotEmpty) {
        attrs.size = fontSize;
      }
    }

    // Inline CSS.
    final String? style = attributes['style'];
    if (style != null) {
      _parseStyleAttribute(style, attrs);
    }

    // Quill CSS classes (ql-size-large, ql-align-center, ...).
    _parseClassAttributes(classes, attrs);

    // Block formatting from the tag name.
    if (tag == 'blockquote') {
      attrs.blockquote = true;
    } else if (tag.startsWith('h') && tag.length == 2) {
      final int? headerLevel = int.tryParse(tag.substring(1));
      if (headerLevel != null && headerLevel >= 1 && headerLevel <= 6) {
        attrs.header = headerLevel;
      }
    } else if (tag == 'pre' || tag == 'code') {
      final String? codeBlock = attributes['data-language'];
      if (codeBlock != null) {
        attrs['code-block'] = codeBlock;
      } else if (tag == 'pre') {
        attrs['code-block'] = true;
      }
    }

    // Alignment and direction attributes.
    final String? align = attributes['align'] ?? attributes['text-align'];
    if (align != null) {
      attrs.align = _parseAlignType(align);
    }

    final String? dir = attributes['dir'];
    if (dir != null) {
      attrs.direction = _parseDirectionType(dir);
    }

    return attrs;
  }

  /// If [element] is a Quill formula (`<span class="ql-formula">`), returns
  /// its source text; otherwise `null`.
  String? extractFormula(html_dom.Element element) {
    final html_dom.CssClassSet classes = element.classes;
    if (classes.contains('${options.classPrefix}-formula')) {
      return element.text;
    }
    return null;
  }

  /// If [element] looks like a mention link, returns its properties as a map
  /// (`class`, `target`, `end-point`, `slug`); otherwise `null`.
  ///
  /// An `<a>` counts as a mention when one of its CSS classes contains the
  /// word `mention`, or when its `href` starts with `about:blank`. The `href`
  /// is split at the last `/` into the `end-point` and the `slug`.
  Map<String, dynamic>? extractMention(html_dom.Element element) {
    if (element.localName?.toLowerCase() == 'a') {
      final String? href = element.attributes['href'];
      final html_dom.CssClassSet classes = element.classes;

      if (classes.any((String c) => c.contains('mention')) ||
          (href != null && href.startsWith('about:blank'))) {
        final Map<String, dynamic> mention = <String, dynamic>{};

        final String? classAttr = element.attributes['class'];
        if (classAttr != null) {
          mention['class'] = classAttr;
        }

        final String? target = element.attributes['target'];
        if (target != null) {
          mention['target'] = target;
        }

        if (href != null && href != 'about:blank') {
          final List<String> parts = href.split('/');
          if (parts.length >= 2) {
            mention['end-point'] = parts.sublist(0, parts.length - 1).join('/');
            mention['slug'] = parts.last;
          }
        }

        return mention;
      }
    }
    return null;
  }

  /// Applies the declarations of an inline `style` attribute to [attrs].
  ///
  /// Understood properties: `color`, `background` / `background-color`,
  /// `text-align`, `direction`, `padding-left` / `padding-right` (turned into
  /// an indent level), `font-family` and `font-size`. Everything else is
  /// ignored.
  void _parseStyleAttribute(String style, TbytesOpAttributes attrs) {
    final List<String> styles = style.split(';');
    for (final String styleEntry in styles) {
      final List<String> parts = styleEntry.split(':');
      if (parts.length == 2) {
        final String property = parts[0].trim().toLowerCase();
        final String value = parts[1].trim();

        switch (property) {
          case 'color':
            attrs.color = _convertRgbToHex(value);
            break;
          case 'background-color':
          case 'background':
            attrs.background = _convertRgbToHex(value);
            break;
          case 'text-align':
            attrs.align = _parseAlignType(value);
            break;
          case 'direction':
            attrs.direction = _parseDirectionType(value);
            break;
          case 'padding-left':
          case 'padding-right':
            // A rough approximation: every 3 units of padding is one indent
            // level.
            final RegExpMatch? indentMatch = RegExp(
              r'(\d+(?:\.\d+)?)\s*(?:em|px)',
            ).firstMatch(value);
            if (indentMatch != null) {
              final double? indentValue = double.tryParse(
                indentMatch.group(1) ?? '',
              );
              if (indentValue != null) {
                attrs.indent = (indentValue / 3).round();
              }
            }
            break;
          case 'font-family':
            attrs.font = _parseFontFamily(value);
            break;
          case 'font-size':
            attrs.size = _parseFontSize(value);
            break;
        }
      }
    }
  }

  /// Reads Quill's formatting classes, for example `ql-size-large`,
  /// `ql-align-center` or `ql-indent-2`, into [attrs].
  ///
  /// Only classes that start with [TbytesHtmlToDeltaOptions.classPrefix]
  /// followed by `-` are considered.
  void _parseClassAttributes(Set<String> classes, TbytesOpAttributes attrs) {
    for (final String className in classes) {
      if (!className.startsWith(options.classPrefix)) continue;

      final String suffix = className.substring(options.classPrefix.length);
      if (suffix.isEmpty || !suffix.startsWith('-')) continue;

      final String attrName = suffix.substring(1);

      if (attrName.startsWith('font-')) {
        attrs.font = attrName.substring('font-'.length);
      } else if (attrName.startsWith('size-')) {
        attrs.size = attrName.substring('size-'.length);
      } else if (attrName.startsWith('color-')) {
        attrs.color = attrName.substring('color-'.length);
      } else if (attrName.startsWith('background-')) {
        attrs.background = attrName.substring('background-'.length);
      } else if (attrName.startsWith('indent-')) {
        final int? indentValue = int.tryParse(
          attrName.substring('indent-'.length),
        );
        if (indentValue != null) {
          attrs.indent = indentValue;
        }
      } else if (attrName.startsWith('align-')) {
        attrs.align = _parseAlignType(attrName.substring('align-'.length));
      }
      // `ql-formula`, `ql-video` and `ql-image` are handled elsewhere, by the
      // embed code in the converter and block processor.
    }
  }

  /// Returns [classList] as a set.
  Set<String> _parseClasses(Iterable<String> classList) {
    return classList.toSet();
  }

  /// Maps a CSS alignment keyword to a [TbytesAlignType], or `null` when the
  /// keyword is not recognised.
  TbytesAlignType? _parseAlignType(String value) {
    final String normalized = value.toLowerCase().trim();
    switch (normalized) {
      case 'left':
        return TbytesAlignType.left;
      case 'center':
        return TbytesAlignType.center;
      case 'right':
        return TbytesAlignType.right;
      case 'justify':
        return TbytesAlignType.justify;
      default:
        return null;
    }
  }

  /// Maps `ltr` / `rtl` to a [TbytesDirectionType], or `null` otherwise.
  TbytesDirectionType? _parseDirectionType(String value) {
    final String normalized = value.toLowerCase().trim();
    switch (normalized) {
      case 'ltr':
        return TbytesDirectionType.ltr;
      case 'rtl':
        return TbytesDirectionType.rtl;
      default:
        return null;
    }
  }

  /// Returns a new attribute set made of [base] overlaid with [additional].
  /// When both define the same key, [additional] wins.
  TbytesOpAttributes _mergeAttributes(
    TbytesOpAttributes base,
    TbytesOpAttributes additional,
  ) {
    final TbytesOpAttributes merged = TbytesOpAttributes();
    merged.attrs.addAll(base.attrs);
    merged.attrs.addAll(additional.attrs);
    return merged;
  }

  /// Extracts the first font name from a CSS `font-family` list.
  ///
  /// Quotes are removed and only the first family is kept, because Quill
  /// stores a single font name. Example:
  /// `Poppins, "Helvetica Neue", Arial` becomes `Poppins`.
  String _parseFontFamily(String fontFamily) {
    if (fontFamily.trim().isEmpty) return fontFamily;

    final String cleaned = fontFamily.replaceAll(RegExp('["\']'), '');
    final Iterable<String> fonts = cleaned
        .split(',')
        .map((String f) => f.trim())
        .where((String f) => f.isNotEmpty);

    return fonts.isNotEmpty ? fonts.first : fontFamily.trim();
  }

  /// Converts a CSS `font-size` to the form Quill stores.
  ///
  /// * Named sizes (`small`, `normal`, `large`, `huge`) are kept.
  /// * `px` values lose their unit: `12px` becomes `12`.
  /// * `pt` is converted to px (1pt = 1.333px): `12pt` becomes `16`.
  /// * `em` and `rem` are converted assuming a 16px base: `1.5em` becomes `24`.
  /// * Plain numbers are kept as a number string.
  /// * Anything else is returned lower-cased and unchanged.
  String _parseFontSize(String fontSize) {
    final String trimmed = fontSize.trim().toLowerCase();

    if (<String>['small', 'normal', 'large', 'huge'].contains(trimmed)) {
      return trimmed;
    }

    final RegExpMatch? pxMatch = RegExp(
      r'^(\d+(?:\.\d+)?)\s*px$',
    ).firstMatch(trimmed);
    if (pxMatch != null) {
      return pxMatch.group(1)!;
    }

    final RegExpMatch? ptMatch = RegExp(
      r'^(\d+(?:\.\d+)?)\s*pt$',
    ).firstMatch(trimmed);
    if (ptMatch != null) {
      final double? value = double.tryParse(ptMatch.group(1)!);
      if (value != null) {
        return (value * 1.333).round().toString();
      }
    }

    final RegExpMatch? emMatch = RegExp(
      r'^(\d+(?:\.\d+)?)\s*em$',
    ).firstMatch(trimmed);
    if (emMatch != null) {
      final double? value = double.tryParse(emMatch.group(1)!);
      if (value != null) {
        return (value * 16).round().toString();
      }
    }

    final RegExpMatch? remMatch = RegExp(
      r'^(\d+(?:\.\d+)?)\s*rem$',
    ).firstMatch(trimmed);
    if (remMatch != null) {
      final double? value = double.tryParse(remMatch.group(1)!);
      if (value != null) {
        return (value * 16).round().toString();
      }
    }

    final double? numValue = double.tryParse(trimmed);
    if (numValue != null) {
      return numValue.toString();
    }

    return trimmed;
  }

  /// Normalises a CSS colour to something Quill can store.
  ///
  /// * Windows/Office system colours (`windowtext`, `highlight`, ...) become
  ///   fixed hex values.
  /// * Hex colours (`#rrggbb`) pass through.
  /// * `rgb(r, g, b)` / `rgba(r, g, b, a)` become `#rrggbb` (alpha is dropped):
  ///   `rgb(193, 46, 46)` becomes `#c12e2e`.
  /// * A name from the small allow-list of common colour names (`red`,
  ///   `blue`, `grey`, `transparent`, ...) passes through unchanged.
  /// * **Any other value falls back to black (`#000000`)**, because it cannot
  ///   be represented safely.
  String _convertRgbToHex(String colorValue) {
    if (colorValue.trim().isEmpty) return colorValue;

    const Map<String, String> wordColors = <String, String>{
      'windowtext': '#000000',
      'windowframe': '#000000',
      'highlighttext': '#ffffff',
      'highlight': '#ffff00',
      'buttontext': '#000000',
      'buttonface': '#f0f0f0',
      'graytext': '#808080',
      'infotext': '#000000',
      'infobackground': '#ffffe1',
    };
    final String? mapped = wordColors[colorValue.trim().toLowerCase()];
    if (mapped != null) return mapped;

    if (colorValue.startsWith('#')) return colorValue;

    final RegExpMatch? rgbMatch = RegExp(
      r'rgba?\((\d+),\s*(\d+),\s*(\d+)(?:,\s*[\d.]+)?\)',
    ).firstMatch(colorValue);
    if (rgbMatch != null) {
      final int r = int.parse(rgbMatch.group(1)!);
      final int g = int.parse(rgbMatch.group(2)!);
      final int b = int.parse(rgbMatch.group(3)!);
      return '#${r.toRadixString(16).padLeft(2, '0')}'
          '${g.toRadixString(16).padLeft(2, '0')}'
          '${b.toRadixString(16).padLeft(2, '0')}';
    }

    const Set<String> supportedLiterals = <String>{
      'transparent',
      'black',
      'black12',
      'black26',
      'black38',
      'black45',
      'black54',
      'black87',
      'white',
      'white10',
      'white12',
      'white24',
      'white30',
      'white38',
      'white54',
      'white60',
      'white70',
      'red',
      'redAccent',
      'amber',
      'amberAccent',
      'yellow',
      'yellowAccent',
      'teal',
      'tealAccent',
      'purple',
      'purpleAccent',
      'pink',
      'pinkAccent',
      'orange',
      'orangeAccent',
      'deepOrange',
      'deepOrangeAccent',
      'indigo',
      'indigoAccent',
      'lime',
      'limeAccent',
      'grey',
      'blueGrey',
      'green',
      'greenAccent',
      'lightGreen',
      'lightGreenAccent',
      'blue',
      'blueAccent',
      'lightBlue',
      'lightBlueAccent',
      'cyan',
      'cyanAccent',
      'brown',
    };

    if (supportedLiterals.contains(colorValue.trim())) return colorValue;

    return '#000000';
  }
}

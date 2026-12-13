// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.
//
// Adapted from `vsc_quill_delta_to_html` (MIT, Visual Systems Corporation).
// See THIRD_PARTY_NOTICES.md.

import 'dart:math';

import 'link_sanitizer.dart';
import 'mention.dart';
import 'mention_sanitizer.dart';
import 'tbytes_attribute_sanitizer_options.dart';
import 'tbytes_attributes.dart';
import 'value_helpers.dart';
import 'value_types.dart';

/// Validates a [TbytesOpAttributes] set and returns a cleaned copy.
///
/// Use this when Delta attributes come from an untrusted source (user input,
/// a web page, a pasted document) before you store or render them. Every known
/// attribute is checked against a strict rule; anything that fails is dropped.
/// Attributes this class does not know about are treated as custom and kept.
///
/// `TbytesHtmlToDeltaConverter` does **not** call this automatically, so the
/// converter output is a faithful translation of the HTML. Call [sanitize] on
/// the attributes yourself when you need the extra safety.
class TbytesOpAttributeSanitizer {
  /// Returns a new [TbytesOpAttributes] containing only the valid attributes
  /// of [dirtyAttrs]. The input is not modified.
  ///
  /// What the rules do:
  ///
  /// * Boolean formats (`bold`, `italic`, `underline`, `strike`, `code`,
  ///   `blockquote`, `code-block`, `renderAsBlock`) are kept as `true` when
  ///   truthy.
  /// * Colours (`color`, `background`) accept hex (`#rgb`, `#rrggbb`),
  ///   `rgb(r, g, b)` (converted to hex) and plain colour names. Windows
  ///   system colours that Word and Outlook emit, such as `windowtext`, are
  ///   mapped to a real hex value. 8-digit hex needs
  ///   [TbytesOpAttributeSanitizerOptions.allow8DigitHexColors].
  /// * `font`, `size`, `width`, `target` and `rel` must match their pattern.
  /// * `link` is passed through [TbytesLinkSanitizer].
  /// * `header` is capped at 6 and `indent` at 30.
  /// * `script`, `list`, `align` and `direction` must be a known enum value.
  /// * `mention` is cleaned with [TbytesMentionSanitizer].
  static TbytesOpAttributes sanitize(
    TbytesOpAttributes dirtyAttrs,
    TbytesOpAttributeSanitizerOptions sanitizeOptions,
  ) {
    final TbytesOpAttributes cleanAttrs = TbytesOpAttributes();

    if (dirtyAttrs.attrs.isEmpty) {
      return cleanAttrs;
    }

    const List<String> booleanAttrs = <String>[
      'bold',
      'italic',
      'underline',
      'strike',
      'code',
      'blockquote',
      'code-block',
      'renderAsBlock',
    ];

    const List<String> colorAttrs = <String>['background', 'color'];

    final String? font = dirtyAttrs.font;
    final String? size = dirtyAttrs.size;
    final String? link = dirtyAttrs.link;
    final TbytesScriptType? script = dirtyAttrs.script;
    final TbytesListType? list = dirtyAttrs.list;
    final num? header = dirtyAttrs.header;
    final TbytesAlignType? align = dirtyAttrs.align;
    final TbytesDirectionType? direction = dirtyAttrs.direction;
    final num? indent = dirtyAttrs.indent;
    final bool? mentions = dirtyAttrs.mentions;
    final TbytesMention? mention = dirtyAttrs.mention;
    final String? width = dirtyAttrs.width;
    final String? target = dirtyAttrs.target;
    final String? rel = dirtyAttrs.rel;
    final dynamic codeBlock = dirtyAttrs['code-block'];

    // Every key handled below. Keys NOT in this list are custom attributes and
    // are copied through untouched at the end.
    const List<String> sanitizedAttrs = <String>[
      ...booleanAttrs,
      ...colorAttrs,
      'font',
      'size',
      'link',
      'script',
      'list',
      'header',
      'align',
      'direction',
      'indent',
      'mentions',
      'mention',
      'width',
      'target',
      'rel',
      'code-block',
    ];

    for (final String prop in booleanAttrs) {
      final dynamic v = dirtyAttrs[prop];
      if (tbytesIsTruthy(v)) {
        cleanAttrs[prop] = true;
      }
    }

    for (final String prop in colorAttrs) {
      final dynamic val = dirtyAttrs[prop];
      if (tbytesIsTruthy(val)) {
        final String colorStr = val.toString();

        // Word/Outlook emit Windows system colour names that mean nothing
        // outside Windows. Map them to a fixed hex value.
        const Map<String, String> wordColorMap = <String, String>{
          'windowtext': '#000000',
          'windowframe': '#000000',
          'highlighttext': '#000000',
          'highlight': '#ffff00',
          'buttontext': '#000000',
          'buttonface': '#f0f0f0',
          'graytext': '#808080',
          'infotext': '#000000',
          'infobackground': '#ffffe1',
        };

        final String? mapped = wordColorMap[colorStr.toLowerCase()];
        if (mapped != null) {
          cleanAttrs[prop] = mapped;
          continue; // Already clean; skip further validation.
        }

        if (TbytesOpAttributeSanitizer.isValidRGBColor(colorStr)) {
          cleanAttrs[prop] = TbytesOpAttributeSanitizer.rgbToHex(colorStr);
        } else if (TbytesOpAttributeSanitizer.isValidHexColor(colorStr)) {
          if (colorStr.length == 9) {
            // #AARRGGBB (Flutter order) -> #RRGGBBAA (web order).
            if (sanitizeOptions.allow8DigitHexColors) {
              cleanAttrs[prop] =
                  '#${colorStr.substring(3)}${colorStr.substring(1, 3)}';
            }
          } else {
            cleanAttrs[prop] = colorStr;
          }
        } else if (TbytesOpAttributeSanitizer.isValidColorLiteral(colorStr)) {
          cleanAttrs[prop] = colorStr;
        }
      }
    }

    if (tbytesIsTruthy(font) &&
        TbytesOpAttributeSanitizer.isValidFontName(font.toString())) {
      cleanAttrs.font = font;
    }

    if (tbytesIsTruthy(size) &&
        TbytesOpAttributeSanitizer.isValidSize(size.toString())) {
      cleanAttrs.size = size;
    }

    if (tbytesIsTruthy(width) &&
        TbytesOpAttributeSanitizer.isValidWidth(width.toString())) {
      cleanAttrs.width = width;
    }

    if (tbytesIsTruthy(link)) {
      cleanAttrs.link = TbytesLinkSanitizer.sanitize(
        link.toString(),
        sanitizeOptions,
      );
    }

    if (tbytesIsTruthy(target) &&
        TbytesOpAttributeSanitizer.isValidTarget(target.toString())) {
      cleanAttrs.target = target;
    }

    if (tbytesIsTruthy(rel) &&
        TbytesOpAttributeSanitizer.isValidRel(rel.toString())) {
      cleanAttrs.rel = rel;
    }

    // `code-block` is either `true` or a language name such as `dart`.
    if (tbytesIsTruthy(codeBlock)) {
      if (TbytesOpAttributeSanitizer.isValidLang(codeBlock)) {
        cleanAttrs['code-block'] = codeBlock;
      } else {
        cleanAttrs['code-block'] = tbytesIsTruthy(codeBlock);
      }
    }

    if (script == TbytesScriptType.subscript ||
        script == TbytesScriptType.superscript) {
      cleanAttrs.script = script;
    }

    if (list == TbytesListType.bullet ||
        list == TbytesListType.ordered ||
        list == TbytesListType.checked ||
        list == TbytesListType.unchecked) {
      cleanAttrs.list = list;
    }

    if (tbytesIsTruthy(header)) {
      cleanAttrs.header = min(header!, 6);
    }

    const List<TbytesAlignType> alignments = <TbytesAlignType>[
      TbytesAlignType.center,
      TbytesAlignType.right,
      TbytesAlignType.justify,
      TbytesAlignType.left,
    ];
    if (alignments.contains(align)) {
      cleanAttrs.align = align;
    }

    // Left-to-right is the default, so only right-to-left is stored.
    if (direction == TbytesDirectionType.rtl) {
      cleanAttrs.direction = direction;
    }

    if (tbytesIsTruthy(indent)) {
      cleanAttrs.indent = min(indent!, 30);
    }

    if (tbytesIsTruthy(mentions) && tbytesIsTruthy(mention)) {
      final TbytesMention sanitizedMention = TbytesMentionSanitizer.sanitize(
        mention!,
        sanitizeOptions,
      );
      if (sanitizedMention.attrs.isNotEmpty) {
        cleanAttrs.mentions = mentions;
        cleanAttrs.mention = sanitizedMention;
      }
    }

    // Custom attributes (anything this class does not know) are kept as they
    // are, so app-specific formats survive sanitizing.
    cleanAttrs.attrs.addEntries(
      dirtyAttrs.attrs.entries.where(
        (MapEntry<String, dynamic> entry) =>
            !sanitizedAttrs.contains(entry.key),
      ),
    );
    return cleanAttrs;
  }

  /// Converts `rgb(r, g, b)` or `rgba(r, g, b, a)` to `#rrggbb`.
  ///
  /// Example: `rgb(193, 46, 46)` becomes `#c12e2e`. The alpha channel is
  /// ignored. A value that is not in `rgb(...)` form is returned unchanged.
  static String rgbToHex(String rgbColor) {
    final RegExpMatch? rgbMatch = RegExp(
      r'rgba?\((\d+),\s*(\d+),\s*(\d+)(?:,\s*[\d.]+)?\)',
    ).firstMatch(rgbColor);

    if (rgbMatch != null) {
      final int r = int.parse(rgbMatch.group(1)!);
      final int g = int.parse(rgbMatch.group(2)!);
      final int b = int.parse(rgbMatch.group(3)!);

      final String rHex = r.toRadixString(16).padLeft(2, '0');
      final String gHex = g.toRadixString(16).padLeft(2, '0');
      final String bHex = b.toRadixString(16).padLeft(2, '0');

      return '#$rHex$gHex$bHex';
    }

    return rgbColor;
  }

  /// Whether [colorStr] is a hex colour: `#rgb`, `#rrggbb` or `#aarrggbb`.
  static bool isValidHexColor(String colorStr) {
    return RegExp(
      r'^#([0-9A-F]{6}|[0-9A-F]{3}|[0-9A-F]{8})$',
      caseSensitive: false,
    ).hasMatch(colorStr);
  }

  /// Whether [colorStr] looks like a colour name: 1–50 letters only.
  static bool isValidColorLiteral(String colorStr) {
    return RegExp(r'^[a-z]{1,50}$', caseSensitive: false).hasMatch(colorStr);
  }

  /// Whether [colorStr] is `rgb(r, g, b)` with each channel in 0–255.
  static bool isValidRGBColor(String colorStr) {
    final RegExp re = RegExp(
      r'^rgb\(((0|25[0-5]|2[0-4]\d|1\d\d|0?\d?\d),\s*){2}(0|25[0-5]|2[0-4]\d|1\d\d|0?\d?\d)\)$',
      caseSensitive: false,
    );
    return re.hasMatch(colorStr);
  }

  /// Whether [fontName] is 1–30 letters, digits, spaces, `-` or `_`.
  static bool isValidFontName(String fontName) {
    return RegExp(
      r'^[a-z\s0-9\-_ ]{1,30}$',
      caseSensitive: false,
    ).hasMatch(fontName);
  }

  /// Whether [size] is a named size (`small`, `normal`, `large`, `huge`) or a
  /// plain number such as `14` or `14.5`. Units like `px` are not allowed.
  static bool isValidSize(String size) {
    if (<String>['small', 'normal', 'large', 'huge']
        .contains(size.toLowerCase())) {
      return true;
    }
    return RegExp(r'^\d+(?:\.\d+)?$').hasMatch(size);
  }

  /// Whether [width] is a number with an optional `px`, `em` or `%` unit.
  static bool isValidWidth(String width) {
    return RegExp(r'^[0-9]*(px|em|%)?$').hasMatch(width);
  }

  /// Whether [target] is 1–50 letters, digits, `_` or `-`.
  static bool isValidTarget(String target) {
    return RegExp(r'^[_a-zA-Z0-9\-]{1,50}$').hasMatch(target);
  }

  /// Whether [relStr] is 1–250 letters, spaces or `-`.
  static bool isValidRel(String relStr) {
    return RegExp(
      r'^[a-zA-Z\s\-]{1,250}$',
      caseSensitive: false,
    ).hasMatch(relStr);
  }

  /// Whether [lang] is a valid `code-block` value: a [bool], or a language
  /// name of 1–50 letters, spaces, `-`, `\`, `/` or `+` (for example `c++`).
  static bool isValidLang(dynamic lang) {
    if (lang is bool) {
      return true;
    }
    return RegExp(
      r'^[a-zA-Z\s\-\\/+]{1,50}$',
      caseSensitive: false,
    ).hasMatch(lang.toString());
  }
}

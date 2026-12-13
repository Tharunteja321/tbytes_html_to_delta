// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.

/// Convert HTML into Quill Delta, in pure Dart.
///
/// Give [TbytesHtmlToDeltaConverter] an HTML string and it returns the Delta
/// operations a Quill editor (for example `flutter_quill`) can load. It
/// understands paragraphs, headings, bold / italic / underline / strike,
/// links, colours, fonts and sizes, alignment, lists and checklists, block
/// quotes, code blocks, tables, images, videos, formulas and mentions.
///
/// The package has no Flutter dependency, so it also runs on the server and
/// in command-line tools.
///
/// ```dart
/// import 'package:tbytes_html_to_delta/tbytes_html_to_delta.dart';
///
/// final List<Map<String, dynamic>> delta =
///     TbytesHtmlToDeltaConverter('<p>Hello <b>world</b></p>').convert();
/// ```
///
/// See the package README for a full usage guide, and `example/` for a
/// runnable demo.
library;

// Converter and its settings.
export 'src/html_to_delta_converter.dart' show TbytesHtmlToDeltaConverter;
export 'src/html_to_delta_options.dart' show TbytesHtmlToDeltaOptions;

// Delta attribute model and the value enums used by it.
export 'src/mention.dart' show TbytesMention;
export 'src/tbytes_attributes.dart' show TbytesOpAttributes;
export 'src/value_types.dart'
    show
        TbytesAlignType,
        TbytesDirectionType,
        TbytesEnumValueType,
        TbytesListType,
        TbytesScriptType;

// Optional sanitizing utilities for untrusted input. The converter does not
// call these automatically.
export 'src/link_sanitizer.dart' show TbytesLinkSanitizer, TbytesUrlUtils;
export 'src/mention_sanitizer.dart' show TbytesMentionSanitizer;
export 'src/tbytes_attribute_sanitizer.dart' show TbytesOpAttributeSanitizer;
export 'src/tbytes_attribute_sanitizer_options.dart'
    show TbytesOpAttributeSanitizerOptions, TbytesUrlSanitizer;

// Note: TbytesHtmlElementProcessor, TbytesBlockProcessor and
// TbytesDeltaBuilder are intentionally NOT exported. They are internal
// implementation details of the converter.

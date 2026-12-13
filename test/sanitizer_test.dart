// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.

import 'package:tbytes_html_to_delta/tbytes_html_to_delta.dart';
// Internal helpers are imported directly only to test them.
import 'package:tbytes_html_to_delta/src/value_helpers.dart';
import 'package:test/test.dart';

void main() {
  group('tbytesIsTruthy', () {
    test('matches JavaScript falsy values', () {
      expect(tbytesIsTruthy(null), isFalse);
      expect(tbytesIsTruthy(''), isFalse);
      expect(tbytesIsTruthy(false), isFalse);
      expect(tbytesIsTruthy(0), isFalse);
      expect(tbytesIsTruthy(double.nan), isFalse);
    });

    test('treats everything else as truthy', () {
      expect(tbytesIsTruthy('x'), isTrue);
      expect(tbytesIsTruthy(true), isTrue);
      expect(tbytesIsTruthy(3), isTrue);
    });
  });

  group('TbytesOpAttributes', () {
    test('setting a property to null removes it', () {
      final TbytesOpAttributes attrs = TbytesOpAttributes(bold: true);
      expect(attrs.attrs, <String, dynamic>{'bold': true});
      attrs.bold = null;
      expect(attrs.attrs, isEmpty);
    });

    test('numeric size is returned as a string', () {
      final TbytesOpAttributes attrs = TbytesOpAttributes();
      attrs['size'] = 14;
      expect(attrs.size, '14');
    });

    test('enum properties round-trip through their Quill value', () {
      final TbytesOpAttributes attrs = TbytesOpAttributes(
        list: TbytesListType.ordered,
        align: TbytesAlignType.center,
      );
      expect(attrs.attrs['list'], 'ordered');
      expect(attrs.list, TbytesListType.ordered);
      expect(attrs.align, TbytesAlignType.center);
    });

    test('equal attribute sets have equal hash codes', () {
      final TbytesOpAttributes a = TbytesOpAttributes(bold: true);
      final TbytesOpAttributes b = TbytesOpAttributes(bold: true);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });
  });

  group('TbytesOpAttributeSanitizer', () {
    final TbytesOpAttributeSanitizerOptions options =
        TbytesOpAttributeSanitizerOptions();

    test('rgbToHex converts rgb() to hex', () {
      expect(TbytesOpAttributeSanitizer.rgbToHex('rgb(193, 46, 46)'),
          '#c12e2e');
    });

    test('hex colour validation', () {
      expect(TbytesOpAttributeSanitizer.isValidHexColor('#fff'), isTrue);
      expect(TbytesOpAttributeSanitizer.isValidHexColor('#ff0000'), isTrue);
      expect(TbytesOpAttributeSanitizer.isValidHexColor('#ggg'), isFalse);
    });

    test('size validation allows names and plain numbers only', () {
      expect(TbytesOpAttributeSanitizer.isValidSize('large'), isTrue);
      expect(TbytesOpAttributeSanitizer.isValidSize('14.5'), isTrue);
      expect(TbytesOpAttributeSanitizer.isValidSize('14px'), isFalse);
    });

    test('sanitize cleans known attributes and keeps custom ones', () {
      final TbytesOpAttributes dirty = TbytesOpAttributes(
        bold: true,
        color: 'windowtext',
        header: 9,
        indent: 99,
        link: 'javascript:alert(1)',
      );
      dirty['custom'] = 1;

      final TbytesOpAttributes clean =
          TbytesOpAttributeSanitizer.sanitize(dirty, options);

      expect(clean.attrs, <String, dynamic>{
        'bold': true,
        'color': '#000000',
        'header': 6,
        'indent': 30,
        'link': 'unsafe:javascript:alert(1)',
        'custom': 1,
      });
    });

    test('8-digit hex colours are dropped unless allowed', () {
      final TbytesOpAttributes dirty = TbytesOpAttributes(color: '#80ff0000');

      expect(
        TbytesOpAttributeSanitizer.sanitize(dirty, options).color,
        isNull,
      );
      expect(
        TbytesOpAttributeSanitizer.sanitize(
          dirty,
          TbytesOpAttributeSanitizerOptions(allow8DigitHexColors: true),
        ).color,
        '#ff000080',
      );
    });

    test('empty input returns empty output', () {
      expect(
        TbytesOpAttributeSanitizer.sanitize(TbytesOpAttributes(), options)
            .attrs,
        isEmpty,
      );
    });
  });

  group('TbytesLinkSanitizer', () {
    final TbytesOpAttributeSanitizerOptions options =
        TbytesOpAttributeSanitizerOptions();

    test('allowed schemes pass through and quotes are escaped', () {
      expect(
        TbytesLinkSanitizer.sanitize('https://a.dev/?q="x"', options),
        'https://a.dev/?q=&quot;x&quot;',
      );
    });

    test('unknown schemes are marked unsafe', () {
      expect(
        TbytesLinkSanitizer.sanitize('javascript:alert(1)', options),
        'unsafe:javascript:alert(1)',
      );
    });

    test('a custom URL sanitizer takes priority', () {
      final TbytesOpAttributeSanitizerOptions custom =
          TbytesOpAttributeSanitizerOptions(
        urlSanitizer: (String url) => 'https://safe.example',
      );
      expect(TbytesLinkSanitizer.sanitize('anything', custom),
          'https://safe.example');
    });
  });

  group('TbytesMentionSanitizer', () {
    test('invalid properties are dropped, valid ones kept', () {
      final TbytesMention dirty = TbytesMention()
        ..class_ = 'bad class!'
        ..id = 'user:42'
        ..target = '_blank'
        ..slug = '42';

      final TbytesMention clean = TbytesMentionSanitizer.sanitize(
        dirty,
        TbytesOpAttributeSanitizerOptions(),
      );

      expect(clean.class_, isNull);
      expect(clean.id, 'user:42');
      expect(clean.target, '_blank');
      expect(clean.slug, '42');
    });
  });
}

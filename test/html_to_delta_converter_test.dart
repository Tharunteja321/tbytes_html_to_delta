// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.

import 'dart:convert';

import 'package:tbytes_html_to_delta/tbytes_html_to_delta.dart';
import 'package:test/test.dart';

/// Converts [html] with default options.
List<Map<String, dynamic>> convert(String html) =>
    TbytesHtmlToDeltaConverter(html).convert();

void main() {
  group('empty and plain input', () {
    test('empty string returns a single newline', () {
      expect(convert(''), <Map<String, dynamic>>[
        <String, dynamic>{'insert': '\n'},
      ]);
    });

    test('whitespace-only string returns a single newline', () {
      expect(convert('   \n  '), <Map<String, dynamic>>[
        <String, dynamic>{'insert': '\n'},
      ]);
    });

    test('text outside any tag gets a trailing newline', () {
      expect(convert('Just text'), <Map<String, dynamic>>[
        <String, dynamic>{'insert': 'Just text\n'},
      ]);
    });

    test('a paragraph becomes text plus a newline', () {
      expect(convert('<p>Hello</p>'), <Map<String, dynamic>>[
        <String, dynamic>{'insert': 'Hello\n'},
      ]);
    });

    test('adjacent paragraphs with no formatting are merged into one op', () {
      expect(convert('<p>One</p><p>Two</p>'), <Map<String, dynamic>>[
        <String, dynamic>{'insert': 'One\nTwo\n'},
      ]);
    });

    test('<br> inserts a newline', () {
      expect(convert('<p>a<br>b</p>'), <Map<String, dynamic>>[
        <String, dynamic>{'insert': 'a\nb\n'},
      ]);
    });
  });

  group('inline formatting', () {
    test('strong becomes bold', () {
      expect(convert('<p>Hello <strong>world</strong></p>'),
          <Map<String, dynamic>>[
            <String, dynamic>{'insert': 'Hello '},
            <String, dynamic>{
              'insert': 'world',
              'attributes': <String, dynamic>{'bold': true},
            },
            <String, dynamic>{'insert': '\n'},
          ]);
    });

    test('nested tags combine their attributes', () {
      expect(convert('<p><em><strong>x</strong></em></p>'),
          <Map<String, dynamic>>[
            <String, dynamic>{
              'insert': 'x',
              'attributes': <String, dynamic>{'italic': true, 'bold': true},
            },
            <String, dynamic>{'insert': '\n'},
          ]);
    });

    test('subscript is written with the Quill value "sub"', () {
      expect(convert('<p>H<sub>2</sub>O</p>'), <Map<String, dynamic>>[
        <String, dynamic>{'insert': 'H'},
        <String, dynamic>{
          'insert': '2',
          'attributes': <String, dynamic>{'script': 'sub'},
        },
        <String, dynamic>{'insert': 'O\n'},
      ]);
    });

    test('links keep href and target', () {
      expect(
        convert(
            '<p><a href="https://tbytes.dev" target="_blank">site</a></p>'),
        <Map<String, dynamic>>[
          <String, dynamic>{
            'insert': 'site',
            'attributes': <String, dynamic>{
              'link': 'https://tbytes.dev',
              'target': '_blank',
            },
          },
          <String, dynamic>{'insert': '\n'},
        ],
      );
    });
  });

  group('style attribute and classes', () {
    test('rgb() colour becomes hex', () {
      expect(
        convert('<p><span style="color: rgb(193, 46, 46)">red</span></p>'),
        <Map<String, dynamic>>[
          <String, dynamic>{
            'insert': 'red',
            'attributes': <String, dynamic>{'color': '#c12e2e'},
          },
          <String, dynamic>{'insert': '\n'},
        ],
      );
    });

    test('pt font sizes are converted to px', () {
      expect(
        convert('<p><span style="font-size: 12pt">a</span></p>'),
        <Map<String, dynamic>>[
          <String, dynamic>{
            'insert': 'a',
            'attributes': <String, dynamic>{'size': '16'},
          },
          <String, dynamic>{'insert': '\n'},
        ],
      );
    });

    test('em font sizes are converted assuming a 16px base', () {
      expect(
        convert('<p><span style="font-size: 1.5em">a</span></p>'),
        <Map<String, dynamic>>[
          <String, dynamic>{
            'insert': 'a',
            'attributes': <String, dynamic>{'size': '24'},
          },
          <String, dynamic>{'insert': '\n'},
        ],
      );
    });

    test('font-family keeps only the first family and strips quotes', () {
      expect(
        convert(
            '''<p><span style="font-family: 'Open Sans', Arial">a</span></p>'''),
        <Map<String, dynamic>>[
          <String, dynamic>{
            'insert': 'a',
            'attributes': <String, dynamic>{'font': 'Open Sans'},
          },
          <String, dynamic>{'insert': '\n'},
        ],
      );
    });

    test('Quill alignment class is read', () {
      expect(
        convert('<p class="ql-align-center">Hi</p>'),
        <Map<String, dynamic>>[
          <String, dynamic>{
            'insert': 'Hi\n',
            'attributes': <String, dynamic>{'align': 'center'},
          },
        ],
      );
    });

    test('Quill background class is read without a leading dash', () {
      expect(
        convert('<p><span class="ql-background-red">x</span></p>'),
        <Map<String, dynamic>>[
          <String, dynamic>{
            'insert': 'x',
            'attributes': <String, dynamic>{'background': 'red'},
          },
          <String, dynamic>{'insert': '\n'},
        ],
      );
    });

    test('a custom class prefix is honoured', () {
      final TbytesHtmlToDeltaConverter converter = TbytesHtmlToDeltaConverter(
        '<p><span class="tb-size-large">Big</span></p>',
        TbytesHtmlToDeltaOptions(classPrefix: 'tb'),
      );
      expect(converter.convert(), <Map<String, dynamic>>[
        <String, dynamic>{
          'insert': 'Big',
          'attributes': <String, dynamic>{'size': 'large'},
        },
        <String, dynamic>{'insert': '\n'},
      ]);
    });
  });

  group('blocks', () {
    test('heading carries its level', () {
      expect(convert('<h2>Title</h2>'), <Map<String, dynamic>>[
        <String, dynamic>{
          'insert': 'Title\n',
          'attributes': <String, dynamic>{'header': 2},
        },
      ]);
    });

    test('block quote', () {
      expect(convert('<blockquote>Quote</blockquote>'),
          <Map<String, dynamic>>[
            <String, dynamic>{
              'insert': 'Quote\n',
              'attributes': <String, dynamic>{'blockquote': true},
            },
          ]);
    });

    test('bullet list', () {
      expect(convert('<ul><li>A</li><li>B</li></ul>'), <Map<String, dynamic>>[
        <String, dynamic>{
          'insert': 'A\nB\n',
          'attributes': <String, dynamic>{'list': 'bullet'},
        },
      ]);
    });

    test('ordered list', () {
      expect(
        convert('<ol><li>One</li><li>Two</li></ol>'),
        <Map<String, dynamic>>[
          <String, dynamic>{
            'insert': 'One\nTwo\n',
            'attributes': <String, dynamic>{'list': 'ordered'},
          },
        ],
      );
    });

    test('checklist item uses data-checked', () {
      expect(
        convert('<ul><li data-checked="true">Done</li></ul>'),
        <Map<String, dynamic>>[
          <String, dynamic>{
            'insert': 'Done\n',
            'attributes': <String, dynamic>{'list': 'checked'},
          },
        ],
      );
    });
  });

  group('embeds', () {
    test('image', () {
      expect(convert('<p><img src="https://x.dev/a.png"></p>'),
          <Map<String, dynamic>>[
            <String, dynamic>{
              'insert': <String, String>{'image': 'https://x.dev/a.png'},
            },
            <String, dynamic>{'insert': '\n'},
          ]);
    });

    test('image without src is ignored', () {
      expect(convert('<p><img></p>'), <Map<String, dynamic>>[
        <String, dynamic>{'insert': '\n'},
      ]);
    });

    test('formula', () {
      expect(convert('<p><span class="ql-formula">e=mc^2</span></p>'),
          <Map<String, dynamic>>[
            <String, dynamic>{
              'insert': <String, String>{'formula': 'e=mc^2'},
            },
            <String, dynamic>{'insert': '\n'},
          ]);
    });

    test('mention link becomes text with mention attributes', () {
      expect(
        convert(
          '<p><a class="mention" href="https://app.example.com/users/42" '
          'target="_blank">@Jane</a></p>',
        ),
        <Map<String, dynamic>>[
          <String, dynamic>{
            'insert': '@Jane',
            'attributes': <String, dynamic>{
              'link': 'https://app.example.com/users/42',
              'target': '_blank',
              'mentions': true,
              'mention': <String, String>{
                'class': 'mention',
                'target': '_blank',
                'slug': '42',
                'end-point': 'https://app.example.com/users',
              },
            },
          },
          <String, dynamic>{'insert': '\n'},
        ],
      );
    });
  });

  group('output helpers', () {
    test('convertToJson matches convert', () {
      final TbytesHtmlToDeltaConverter converter = TbytesHtmlToDeltaConverter(
        '<p>Hello <b>world</b></p>',
      );
      expect(jsonDecode(converter.convertToJson()), converter.convert());
    });

    test('result always ends with a newline', () {
      final List<Map<String, dynamic>> ops =
          convert('<p><img src="https://x.dev/a.png"></p>');
      expect(ops.last['insert'], '\n');
    });
  });
}

# tbytes_html_to_delta

Convert HTML into [Quill Delta](https://quilljs.com/docs/delta/) in pure Dart.
Give it an HTML string and get back the list of operations a Quill editor —
such as [`flutter_quill`](https://pub.dev/packages/flutter_quill) — can load.
No Flutter dependency, no platform channels, no WebView: it runs in Flutter
apps, on the server and in command-line tools alike.

A common use is an app whose backend stores rich text as HTML while the
editor on the device speaks Delta. This package is the bridge between the two.

## Features

| Feature | API | What it does |
|---|---|---|
| 🔄 Convert | `TbytesHtmlToDeltaConverter` | HTML string → Delta operations (`convert()`) or a JSON string (`convertToJson()`) |
| ⚙️ Configure | `TbytesHtmlToDeltaOptions` | Change the CSS class prefix and the list / paragraph tag names |
| 🧩 Typed attributes | `TbytesOpAttributes` | Read and write a Delta attribute map through typed getters and setters |
| 🛡️ Sanitize | `TbytesOpAttributeSanitizer` and friends | Validate attributes that come from untrusted input |

## Supported HTML

| HTML | Delta |
|---|---|
| `<p>`, `<div>`, `<br>` | lines / newlines |
| `<h1>` … `<h6>` | `header: 1…6` |
| `<strong>`, `<b>` | `bold` |
| `<em>`, `<i>` | `italic` |
| `<u>`, `<ins>` | `underline` |
| `<s>`, `<strike>`, `<del>` | `strike` |
| `<code>` | `code` |
| `<sub>`, `<sup>` | `script: sub` / `script: super` |
| `<a href target rel>` | `link`, `target`, `rel` |
| `<blockquote>` | `blockquote` |
| `<pre>` (with optional `data-language`) | `code-block` |
| `<ul>`, `<ol>`, `<li>` | `list: bullet` / `ordered` |
| `<li data-checked="true\|false">` | `list: checked` / `unchecked` |
| `<td>`, `<th>` (with `data-row`) | `table` |
| `<img src>` | image embed |
| `<video src>`, `<iframe src>` | video embed |
| `<span class="ql-formula">` | formula embed |
| `<a class="…mention…">` | `mentions` + `mention` |
| `style="color, background(-color), text-align, direction, padding-left/right, font-family, font-size"` | `color`, `background`, `align`, `direction`, `indent`, `font`, `size` |
| `class="ql-size-*"`, `ql-font-*`, `ql-color-*`, `ql-background-*`, `ql-align-*`, `ql-indent-*` | the matching attribute |
| `<font color face size>` | `color`, `font`, `size` |
| `align`, `dir` attributes | `align`, `direction` |

Nested formatting is combined, so `<b><i>text</i></b>` produces text that is
both bold and italic.

## Getting started

```yaml
dependencies:
  tbytes_html_to_delta: ^0.1.0
```

```dart
import 'package:tbytes_html_to_delta/tbytes_html_to_delta.dart';
```

## Usage

The examples below are trimmed for readability. See
[`example/lib/main.dart`](example/lib/main.dart) for a complete, runnable app
with live conversion.

### 1. Convert HTML to a Delta

```dart
final TbytesHtmlToDeltaConverter converter = TbytesHtmlToDeltaConverter(
  '<p>Hello <strong>world</strong></p>',
);

final List<Map<String, dynamic>> delta = converter.convert();
print(delta);
// [{insert: Hello }, {insert: world, attributes: {bold: true}}, {insert: \n}]
```

The result always ends with a newline, as Quill requires. Empty input returns
`[{insert: \n}]`.

### 2. Load the result into `flutter_quill`

```dart
import 'package:flutter_quill/flutter_quill.dart';

final List<Map<String, dynamic>> delta =
    TbytesHtmlToDeltaConverter(htmlFromServer).convert();

final QuillController controller = QuillController(
  document: Document.fromJson(delta),
  selection: const TextSelection.collapsed(offset: 0),
);
```

`flutter_quill` is **not** a dependency of this package; use whichever Quill
editor and version your app already has.

### 3. Get a JSON string

```dart
final String json = TbytesHtmlToDeltaConverter(html).convertToJson();
// Store it, send it, or pass it to jsonDecode() later.
```

### 4. Use it in a plain Dart program

```dart
// bin/main.dart — no Flutter needed.
import 'package:tbytes_html_to_delta/tbytes_html_to_delta.dart';

void main() {
  const String html = '''
<h2>Release notes</h2>
<ul>
  <li>Faster startup</li>
  <li>Bug fixes</li>
</ul>
''';
  print(TbytesHtmlToDeltaConverter(html).convert());
}
```

### 5. Change the options

If your HTML uses a different CSS class prefix than Quill's `ql`:

```dart
final TbytesHtmlToDeltaConverter converter = TbytesHtmlToDeltaConverter(
  '<p><span class="editor-size-large">Big</span></p>',
  TbytesHtmlToDeltaOptions(classPrefix: 'editor'),
);
```

| Option | Default | Meaning |
|---|---|---|
| `classPrefix` | `ql` | Prefix of formatting classes such as `ql-size-large` |
| `orderedListTag` | `ol` | Tag that marks an ordered list |
| `bulletListTag` | `ul` | Tag that marks a bullet list |
| `paragraphTag` | `p` | Tag that marks a paragraph |
| `listItemTag` | `li` | Tag that marks a list item |

### 6. Sanitize attributes from untrusted input

The converter translates HTML faithfully and does **not** filter it. If the
HTML comes from users or the open web, run the attributes through the
sanitizer before you store or render them:

```dart
final TbytesOpAttributes dirty = TbytesOpAttributes(
  color: 'windowtext',            // Word / Outlook system colour
  link: 'javascript:alert(1)',    // unsafe scheme
  header: 9,                      // out of range
);

final TbytesOpAttributes clean = TbytesOpAttributeSanitizer.sanitize(
  dirty,
  TbytesOpAttributeSanitizerOptions(),
);

print(clean.attrs);
// {color: #000000, link: unsafe:javascript:alert(1), header: 6}
```

## Things to know

- **Block attributes on text.** For a heading, list item, quote or aligned
  paragraph, the block attribute is written on the line's newline **and** on
  the text run of that line (for example `{insert: 'Title\n', attributes:
  {header: 2}}`). Quill treats block formats as line-level; if your editor is
  strict about it, move the block attributes onto the newline operation after
  converting.
- **Neighbouring text with identical formatting is merged** into one
  operation, so two plain paragraphs become a single `{insert: 'One\nTwo\n'}`.
- **Colours.** `rgb()` / `rgba()` become `#rrggbb`. A colour name outside the
  built-in list of common names (`red`, `blue`, `grey`, ...) falls back to
  black rather than being passed on.
- **`<script>` and `<style>`.** Their text is not removed. Strip them first if
  your HTML may contain them.
- **Tables.** Table cells are converted to lines with a `table` attribute taken
  from `data-row`; column and row spans are not interpreted.
- **Unknown tags** are ignored, but their children are still converted.

## Running the example

```bash
cd example
flutter create .        # once, to generate the platform folders
flutter pub get
flutter run
```

The example is a small app: pick a sample or type your own HTML, and the
resulting Delta is shown below it as you type, with a button to copy the JSON.

## Running the tests

```bash
dart pub get
dart test
```

## Third-party licenses

This package depends on `html` and `collection`, and adapts parts of
`vsc_quill_delta_to_html` (attribute model and sanitizers). Full attribution
and license text: [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

## How it works

1. `package:html` parses the string into a DOM tree (repairing malformed
   markup the way a browser does).
2. `TbytesHtmlToDeltaConverter` walks the tree. Block elements (paragraphs,
   headings, lists, quotes, code blocks, table cells) are handed to an internal
   block processor; images, videos and line breaks are handled directly.
3. An internal element processor keeps a stack of attributes, so the
   formatting of every ancestor applies to the text inside it. It reads the tag
   name, legacy attributes, inline `style` and Quill classes.
4. An internal Delta builder collects the operations, merges neighbours with
   identical formatting and makes sure the document ends with a newline.

## Contributing

Issues and pull requests are welcome — please open an issue first for
anything beyond a small fix, so we can discuss the approach. A failing HTML
snippet together with the Delta you expected is the most useful bug report.

## License

MIT — see [LICENSE](LICENSE). Third-party code and dependencies are
separately licensed; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

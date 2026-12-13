# Third-Party Notices

`tbytes_html_to_delta` is licensed under the MIT License (see
[LICENSE](LICENSE)). It contains code adapted from one third-party package and
depends on a small number of others. This file lists all of them, together
with the packages used only by the **example app** and the tests.

---

## Adapted code

### `vsc_quill_delta_to_html`

- **Where it is used:** the attribute model and the sanitizing utilities —
  `lib/src/op_attributes.dart`, `op_attribute_sanitizer.dart`,
  `op_attribute_sanitizer_options.dart`, `mention.dart`,
  `mention_sanitizer.dart`, `link_sanitizer.dart`, `value_types.dart` and the
  `tbytesIsTruthy` helper in `value_helpers.dart`. Each of these files carries
  an "Adapted from" note in its header.
- **What changed:** classes were renamed with a `Tbytes` prefix, split into
  separate files and re-documented; a few small fixes were made (for example
  consistent `hashCode` implementations). The validation rules themselves are
  unchanged.
- **Upstream:** https://github.com/VisualSystemsCorp/vsc_quill_delta_to_html
  (itself a Dart port of the JavaScript `quill-delta-to-html` package)
- **License:** MIT

```
MIT License

Copyright 2023 Visual Systems Corporation

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

---

## Runtime dependencies

These are not copied into this package; they are downloaded by `pub` and are
governed by their own licenses.

| Package | Used for | License |
|---|---|---|
| [`html`](https://pub.dev/packages/html) | Parsing the HTML string into a DOM tree | BSD-3-Clause |
| [`collection`](https://pub.dev/packages/collection) | Deep equality and `firstWhereOrNull` | BSD-3-Clause |

## Development dependencies

| Package | Used for | License |
|---|---|---|
| [`test`](https://pub.dev/packages/test) | Unit tests | BSD-3-Clause |
| [`lints`](https://pub.dev/packages/lints) | Lint rules | BSD-3-Clause |

## Example app only

The example app additionally uses the Flutter SDK (BSD-3-Clause) and
`flutter_lints` (BSD-3-Clause). None of these are dependencies of the package
itself.

> Please verify the license of each dependency on pub.dev before
> redistributing, as licenses can change between versions.

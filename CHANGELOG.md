## 0.1.1

- Shortened the package description in `pubspec.yaml` to fit the pub.dev
  limit of 180 characters. No code changes.

## 0.1.0

- Initial release.
- `TbytesHtmlToDeltaConverter` — convert an HTML string to Quill Delta
  operations (`convert()` returns a list of maps, `convertToJson()` a JSON
  string).
- `TbytesHtmlToDeltaOptions` — configure the CSS class prefix and the
  list / paragraph tag names.
- Supports paragraphs, headings, bold / italic / underline / strike, inline
  code, sub / superscript, links, colours, fonts and sizes, alignment, text
  direction, indentation, ordered / bullet / check lists, block quotes, code
  blocks, table cells, images, videos, formulas and mentions.
- `TbytesOpAttributes` — typed view over a Delta attribute map.
- `TbytesOpAttributeSanitizer`, `TbytesMentionSanitizer` and
  `TbytesLinkSanitizer` — optional utilities to validate attributes that come
  from untrusted input.
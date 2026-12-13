// Copyright (c) 2026 tbytes. Licensed under the MIT License.
// See the LICENSE file in the package root for full license text.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tbytes_html_to_delta/tbytes_html_to_delta.dart';

void main() {
  runApp(const ExampleApp());
}

/// Root widget of the example app.
class ExampleApp extends StatelessWidget {
  /// Creates the example app.
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'tbytes_html_to_delta example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: const ConverterDemoScreen(),
    );
  }
}

/// A named piece of sample HTML the user can load with one tap.
class _Sample {
  const _Sample(this.label, this.html);

  final String label;
  final String html;
}

const List<_Sample> _samples = <_Sample>[
  _Sample(
    'Basics',
    '<h2>Welcome</h2>'
        '<p>Hello <strong>bold</strong>, <em>italic</em> and '
        '<u>underlined</u> text.</p>',
  ),
  _Sample(
    'Lists',
    '<ul><li>First</li><li>Second</li></ul>'
        '<ol><li>One</li><li>Two</li></ol>'
        '<ul><li data-checked="true">Done</li>'
        '<li data-checked="false">To do</li></ul>',
  ),
  _Sample(
    'Styles',
    '<p style="text-align: center">'
        '<span style="color: rgb(193, 46, 46); font-size: 18px">Red text</span>'
        '</p>'
        '<p><span class="ql-background-yellow">Highlighted</span></p>',
  ),
  _Sample(
    'Links & mentions',
    '<p>Visit <a href="https://github.com" target="_blank">GitHub</a> or '
        'ask <a class="mention" href="https://app.example.com/users/42">'
        '@Jane</a>.</p>',
  ),
  _Sample(
    'Embeds',
    '<p>An image:</p><p><img src="https://example.com/logo.png"></p>'
        '<p>A formula: <span class="ql-formula">e=mc^2</span></p>',
  ),
];

/// Screen with an HTML input on top and the converted Delta below it.
///
/// Every edit is converted immediately, so you can see exactly which Delta
/// operations a piece of HTML produces.
class ConverterDemoScreen extends StatefulWidget {
  /// Creates the demo screen.
  const ConverterDemoScreen({super.key});

  @override
  State<ConverterDemoScreen> createState() => _ConverterDemoScreenState();
}

class _ConverterDemoScreenState extends State<ConverterDemoScreen> {
  final TextEditingController _controller = TextEditingController(
    text: _samples.first.html,
  );

  String _json = '';
  int _opCount = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _convert();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Converts the current HTML and stores the pretty-printed result.
  void _convert() {
    try {
      final List<Map<String, dynamic>> ops =
          TbytesHtmlToDeltaConverter(_controller.text).convert();
      _json = const JsonEncoder.withIndent('  ').convert(ops);
      _opCount = ops.length;
      _error = null;
    } catch (e) {
      _json = '';
      _opCount = 0;
      _error = e.toString();
    }
  }

  void _loadSample(_Sample sample) {
    setState(() {
      _controller.text = sample.html;
      _convert();
    });
  }

  Future<void> _copyJson() async {
    await Clipboard.setData(ClipboardData(text: _json));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Delta JSON copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('tbytes_html_to_delta')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text('Samples', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final _Sample sample in _samples)
                ActionChip(
                  label: Text(sample.label),
                  onPressed: () => _loadSample(sample),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('HTML', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            minLines: 5,
            maxLines: 10,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Paste or type HTML here',
            ),
            onChanged: (String _) => setState(_convert),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Delta ($_opCount operations)',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                onPressed: _json.isEmpty ? null : _copyJson,
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy JSON'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              _error ?? _json,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: _error == null ? null : theme.colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

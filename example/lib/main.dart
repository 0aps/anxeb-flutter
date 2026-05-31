// Minimal harness whose only purpose is to force end-to-end compilation of
// the anxeb_flutter library (and its plugins) against the current Flutter SDK.
import 'package:anxeb_flutter/anxeb.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const _ExampleApp());
}

class _ExampleApp extends StatelessWidget {
  const _ExampleApp();

  @override
  Widget build(BuildContext context) {
    // Reference a library symbol so tree-shaking can't drop the import.
    final theme = FieldWidgetTheme(minimal: true);
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('anxeb_flutter loaded: ${theme.runtimeType}'),
        ),
      ),
    );
  }
}

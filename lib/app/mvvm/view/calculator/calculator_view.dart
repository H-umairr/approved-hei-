import 'package:flutter/material.dart';

/// Placeholder — replaced by the feature's real screen.
class CalculatorView extends StatelessWidget {
  const CalculatorView({super.key, this.usd, this.phoneId});
  final double? usd;
  final String? phoneId;

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('Calculator')));
}

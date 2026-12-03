import 'package:flutter/material.dart';

class ResultView extends StatelessWidget {
  const ResultView({super.key, required this.recordId});
  final int recordId;
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('Result')));
}

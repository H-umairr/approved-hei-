import 'package:flutter/widgets.dart';

/// Two layouts, chosen by available width — never by device name.
enum LayoutSize {
  /// Phones: floating pill nav, single column.
  compact,

  /// Tablets / landscape: icon rail, wider content.
  medium;

  static LayoutSize of(double width) => width >= Breakpoints.medium ? LayoutSize.medium : LayoutSize.compact;
}

abstract final class Breakpoints {
  static const double medium = 640;
}

extension ResponsiveX on BuildContext {
  LayoutSize get layout => LayoutSize.of(MediaQuery.sizeOf(this).width);
  bool get isCompact => layout == LayoutSize.compact;
}

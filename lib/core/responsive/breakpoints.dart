import 'package:flutter/widgets.dart';

/// Material 3 window size classes.
enum WindowSize {
  /// Phones in portrait (< 600 dp).
  compact,

  /// Large phones in landscape, small tablets (600–839 dp).
  medium,

  /// Tablets, foldables unfolded (≥ 840 dp).
  expanded;

  static WindowSize fromWidth(double width) {
    if (width >= 840) return WindowSize.expanded;
    if (width >= 600) return WindowSize.medium;
    return WindowSize.compact;
  }

  static WindowSize of(BuildContext context) =>
      fromWidth(MediaQuery.sizeOf(context).width);

  bool get isCompact => this == WindowSize.compact;
  bool get isExpanded => this == WindowSize.expanded;
}

import 'package:flutter/material.dart';

/// App-wide navigator: overlays (HUD) and dialogs without a BuildContext.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// App-wide messenger: snackbars from view models (`'Saved'.showSuccess()`).
final GlobalKey<ScaffoldMessengerState> rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

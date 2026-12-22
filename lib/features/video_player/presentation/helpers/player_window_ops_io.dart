import 'dart:ui' show Rect;

import 'package:window_manager/window_manager.dart';

Future<bool> windowIsMaximized() => windowManager.isMaximized();

Future<Rect?> windowGetBounds() => windowManager.getBounds();

Future<void> windowMaximize() => windowManager.maximize();

Future<void> windowUnmaximize() => windowManager.unmaximize();

Future<void> windowSetBounds(Rect bounds) => windowManager.setBounds(bounds);

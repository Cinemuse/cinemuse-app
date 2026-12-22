import 'package:window_manager/window_manager.dart';

Future<void> setAppWindowFullScreen(bool on) => windowManager.setFullScreen(on);

Future<void> closeAppWindow() => windowManager.close();

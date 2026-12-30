import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/app_shell.dart';
import 'package:t02_studio/models/t02_models.dart';
import 'package:t02_studio/state/t02_controller.dart';
import 'package:t02_studio/theme/t02_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const T02StudioApp());
}

class T02StudioApp extends StatefulWidget {
  const T02StudioApp({super.key, this.controller});
  final T02Controller? controller;

  @override
  State<T02StudioApp> createState() => _T02StudioAppState();
}

class _T02StudioAppState extends State<T02StudioApp> {
  late final T02Controller _ctrl;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _ctrl = widget.controller ?? T02Controller();
    _ctrl.init();
  }

  @override
  void dispose() {
    if (_ownsController) _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _ctrl,
      builder: (context, _) {
        final isLight = _ctrl.themePreset == AppThemePreset.light;
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
                isLight ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness:
                isLight ? Brightness.dark : Brightness.light,
          ),
        );
        return MaterialApp(
          title: 'T02 Studio',
          debugShowCheckedModeBanner: false,
          theme: buildT02Theme(_ctrl.themePreset),
          home: AppShell(ctrl: _ctrl),
        );
      },
    );
  }
}

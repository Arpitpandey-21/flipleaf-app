import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:emanga_app/AppScreen/app.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/services/library_store.dart';
import 'package:emanga_app/services/session_controller.dart';

export 'package:emanga_app/core/app_theme.dart' show AppColors;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SessionController.instance.init();
  LibraryStore.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final darkTheme = AppTheme.dark();

    return MaterialApp(
      title: 'Flip·Leaf',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      theme: darkTheme,
      darkTheme: darkTheme,
      builder: (context, child) {
        return CupertinoTheme(
          data: AppTheme.cupertinoDark(),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const App(),
    );
  }
}

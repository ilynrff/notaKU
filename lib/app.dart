import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'shell/app_shell.dart';

class NotaKuApp extends StatelessWidget {
  const NotaKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NotaKu',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AppShell(),
    );
  }
}

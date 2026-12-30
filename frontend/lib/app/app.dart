import 'package:material_ui/material_ui.dart';
import 'package:moment_app/features/bootstrap/bootstrap_screen.dart';

class MomentApp extends StatelessWidget {
  const MomentApp({super.key});

  ThemeData _theme(Brightness brightness) => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF086555),
      brightness: brightness,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Moment',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: const BootstrapScreen(),
    );
  }
}

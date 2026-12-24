import 'package:material_ui/material_ui.dart';

class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'This build is missing its map configuration '
                '(MAPBOX_ACCESS_TOKEN).\n\nIf you are the developer: fill '
                '.env and run `dart run build_runner build '
                '--delete-conflicting-outputs`, then rebuild.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

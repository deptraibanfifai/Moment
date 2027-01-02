import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'shared/ui.dart';
import 'core/platform.dart' as platform;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  platform.setup();
  // Allow copying a photo URL even when opened as a detail over the feed.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  final p = Preferences(storage: SharedPreferencesAsync());
  runApp(
    ProviderScope(
      overrides: [preferences.overrideWith((_) => p)],
      child: const MomentApp(),
    ),
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moment_app/app/app.dart';

void main() {
  const viewports = [
    Size(360, 800),
    Size(390, 844),
    Size(768, 1024),
    Size(1366, 768),
    Size(1920, 1080),
  ];

  for (final size in viewports) {
    for (final brightness in Brightness.values) {
      testWidgets('Moment at $size in ${brightness.name} mode', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        await tester.pumpWidget(const MomentApp());
        await tester.pumpAndSettle();

        final title = find.text('Moment');
        expect(title, findsOneWidget);
        expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);
        expect(find.text('Ứng dụng đã khởi động.'), findsOneWidget);
        final theme = Theme.of(tester.element(title));
        expect(theme.brightness, brightness);
        expect(theme.useMaterial3, isTrue);
        expect(tester.getCenter(title).dx, closeTo(size.width / 2, 1));
        expect(tester.takeException(), isNull);
      });
    }
  }
}

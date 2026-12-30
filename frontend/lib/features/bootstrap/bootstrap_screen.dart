import 'package:material_ui/material_ui.dart';

class BootstrapScreen extends StatelessWidget {
  const BootstrapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 1.1,
            colors: [
              Color.alphaBlend(
                colors.primary.withValues(alpha: 0.09),
                colors.surface,
              ),
              colors.surface,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _CameraMark(),
                    const SizedBox(height: 24),
                    Text(
                      'Moment',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Ứng dụng đã khởi động.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CameraMark extends StatelessWidget {
  const _CameraMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF149780), Color(0xFF05463E)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x30045247),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: const Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.camera_alt_rounded, size: 60, color: Color(0xFFECFFF7)),
          Positioned(
            top: 24,
            right: 18,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFFFC078),
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(dimension: 9),
            ),
          ),
        ],
      ),
    );
  }
}

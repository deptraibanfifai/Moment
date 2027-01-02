import '../../shared/ui.dart';

enum AuthMode {
  login('/login'),
  register('/register'),
  forgot('/forgot-password'),
  reset('/reset-password');

  const AuthMode(this.path);
  final String path;
}

class AuthLayout extends StatelessWidget {
  const AuthLayout(
    this.title,
    this.child, {
    super.key,
    required this.back,
    this.subtitle,
  });
  final String title, back;
  final String? subtitle;
  final Widget child;
  @override
  Widget build(BuildContext c) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (c, b) => SingleChildScrollView(
          child: Container(
            constraints: BoxConstraints(minHeight: b.maxHeight),
            padding: EdgeInsets.symmetric(
              horizontal: c.compact ? 16 : 38,
              vertical: 18,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    MomentIconButton(
                      LucideIcons.arrowLeft,
                      c.t.back,
                      () => c.go(back),
                    ),
                    const Spacer(),
                    const MomentLanguageSelector(),
                    gap(5),
                    const MomentThemeSwitcher(),
                  ],
                ),
                gap(18),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (b.maxHeight - 142).clamp(0, double.infinity),
                    maxWidth: 480,
                  ),
                  child: Center(
                    child: MomentCard(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Align(child: MomentLogo(size: 50, word: false)),
                          gap(18),
                          Text(
                            title,
                            style: c.type.headlineMedium,
                            textAlign: TextAlign.center,
                          ),
                          if (subtitle != null) ...[
                            gap(6),
                            Text(
                              subtitle!,
                              textAlign: TextAlign.center,
                              style: c.type.bodySmall,
                            ),
                          ],
                          gap(26),
                          child,
                        ],
                      ),
                      padding: c.width < 380
                          ? 16
                          : c.compact
                          ? 22
                          : 36,
                    ),
                  ),
                ),
                gap(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class AuthForm extends ConsumerStatefulWidget {
  const AuthForm(this.mode, {super.key});
  final AuthMode mode;
  @override
  ConsumerState<AuthForm> createState() => _Auth();
}

class _Auth extends ConsumerState<AuthForm> {
  final key = GlobalKey<FormState>();
  final email = TextEditingController(),
      name = TextEditingController(),
      pass = TextEditingController(),
      again = TextEditingController();
  bool busy = false, error = false;
  @override
  void dispose() {
    for (final x in [email, name, pass, again]) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !key.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = false;
    });
    await Future<void>.delayed(context.motion(220));
    if (!mounted) return;
    final p = ref.read(preferences);
    if (!p.demo || widget.mode == AuthMode.login) {
      setState(() {
        error = true;
        busy = false;
      });
      return;
    }
    final repo = ref.read(vault);
    if (widget.mode == AuthMode.reset) {
      repo.verified = false;
      repo.challenge = null;
      toast(context, context.t.demoReset);
      context.go('/login');
    } else {
      final handle = name.text.trim().toLowerCase();
      if (widget.mode == AuthMode.register &&
          repo.people.any((p) => p.handle == handle)) {
        setState(() {
          busy = false;
        });
        toast(context, context.t.nameTaken);
        return;
      }
      repo.startCode(widget.mode == AuthMode.forgot, handle: handle);
      context.go('/verify-email');
    }
  }

  @override
  Widget build(BuildContext c) {
    final t = c.t, m = widget.mode;
    final reg = m == AuthMode.register,
        login = m == AuthMode.login,
        reset = m == AuthMode.reset,
        forgot = m == AuthMode.forgot;
    final demo = ref.watch(preferences.select((p) => p.demo));
    final title = switch (m) {
      AuthMode.login => t.login,
      AuthMode.register => t.join,
      AuthMode.forgot => t.recover,
      AuthMode.reset => t.resetPass,
    };
    return AuthLayout(
      title,
      back: login ? '/welcome' : '/login',
      subtitle: login
          ? t.loginHint
          : reg
          ? t.signupHint
          : reset
          ? t.passwordRules
          : t.recoverHint,
      Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!reset) ...[
              MomentTextField(
                t.email,
                email,
                icon: LucideIcons.mail,
                keyboard: TextInputType.emailAddress,
                validate: (v) => Rules.email(v) ? null : t.invalidEmail,
                action: forgot ? submit : null,
              ),
              gap(),
            ],
            if (reg) ...[
              MomentTextField(
                t.username,
                name,
                icon: LucideIcons.atSign,
                validate: (v) => Rules.username(v) ? null : t.invalidName,
              ),
              gap(),
            ],
            if (!forgot)
              MomentPasswordField(
                reset ? t.newPass : t.password,
                pass,
                (v) => Rules.password(v) ? null : t.passwordRules,
                action: login ? submit : null,
              ),
            if (login)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => c.go('/forgot-password'),
                  child: Text(t.forgot),
                ),
              ),
            if (reg || reset) ...[
              gap(10),
              ValueListenableBuilder(
                valueListenable: pass,
                builder: (c, v, _) {
                  final strength = !Rules.password(v.text)
                      ? 0
                      : v.text.length < 12
                      ? 1
                      : 2;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinearProgressIndicator(
                        value: v.text.isEmpty ? 0 : (strength + 1) / 3,
                        color: [
                          c.c.error,
                          InkTone.warning,
                          InkTone.ok,
                        ][strength],
                        semanticsLabel: t.strength,
                      ),
                      gap(6),
                      Text(
                        v.text.isEmpty
                            ? t.passwordRules
                            : '${t.strength} · ${[t.weak, t.medium, t.strong][strength]}',
                        style: c.type.bodySmall,
                      ),
                    ],
                  );
                },
              ),
              gap(),
              MomentPasswordField(
                t.passAgain,
                again,
                (v) => v == pass.text ? null : t.mismatch,
                action: submit,
              ),
              gap(),
            ],
            if (error) Problem(demo ? t.demoLoginHint : t.authOffline),
            if (!login) ...[
              Text(demo ? t.authDemo : t.authOffline, style: c.type.bodySmall),
              gap(),
            ],
            MomentButton(
              reg
                  ? t.register
                  : forgot
                  ? t.sendCode
                  : title,
              submit,
              busy: busy,
            ),
            gap(6),
            TextButton(
              onPressed: () => c.go(login ? '/register' : '/login'),
              child: Text(login ? t.register : t.login),
            ),
            if (demo && login)
              MomentButton(
                t.tryDemo,
                () {
                  ref.read(preferences).session(true);
                  c.go('/camera');
                },
                secondary: true,
                icon: LucideIcons.play,
              ),
          ],
        ),
      ),
    );
  }
}

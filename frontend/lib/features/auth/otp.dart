import 'dart:async';

import 'package:flutter/services.dart';

import '../../shared/ui.dart';
import 'forms.dart';

class OtpPage extends ConsumerStatefulWidget {
  const OtpPage({super.key});
  @override
  ConsumerState<OtpPage> createState() => _Otp();
}

class _Otp extends ConsumerState<OtpPage> {
  final digits = TextEditingController();
  final focus = FocusNode();
  bool wrong = false;
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer.cancel();
    digits.dispose();
    focus.dispose();
    super.dispose();
  }

  void verify() {
    final s = ref.read(vault);
    if (s.challenge?.check(digits.text, DateTime.now()) == true) {
      s.verified = true;
      context.go(s.recovering ? '/reset-password' : '/setup-profile');
    } else {
      setState(() => wrong = true);
      digits.clear();
      focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext c) {
    final s = ref.watch(vault);
    final code = s.challenge;
    final t = c.t;
    if (code == null) return const SizedBox.shrink();
    final now = DateTime.now(), wait = code.wait(DateTime.now());
    final expired = code.expired(now), locked = code.attempts >= 5;
    return AuthLayout(
      t.verify,
      back: s.recovering ? '/forgot-password' : '/register',
      subtitle: t.otpHint(code.code),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (c, b) => Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    6,
                    (i) => Container(
                      width: b.maxWidth / 7,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.c.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: i == digits.text.length
                              ? c.c.primary
                              : c.c.outlineVariant,
                        ),
                      ),
                      child: ExcludeSemantics(
                        child: Text(
                          i < digits.text.length ? digits.text[i] : '',
                          style: c.type.headlineSmall,
                        ),
                      ),
                    ),
                  ),
                ),
                Semantics(
                  label: t.otpLabel,
                  child: TextField(
                    controller: digits,
                    focusNode: focus,
                    autofocus: true,
                    enableInteractiveSelection: true,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    onSubmitted: (_) => verify(),
                    onChanged: (_) => setState(() => wrong = false),
                    style: TextStyle(
                      color: Colors.transparent,
                      letterSpacing: b.maxWidth / 7,
                    ),
                    showCursor: false,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (expired || locked || wrong)
            Problem(
              expired
                  ? t.expired
                  : locked
                  ? t.tooMany
                  : t.wrong,
            ),
          gap(20),
          MomentButton(
            t.verifyButton,
            digits.text.length == 6 && !expired && !locked ? verify : null,
          ),
          gap(8),
          TextButton(
            onPressed: wait == 0
                ? () {
                    digits.clear();
                    wrong = false;
                    s.resend();
                    focus.requestFocus();
                  }
                : null,
            child: Text(wait == 0 ? t.resend : t.resendIn(wait)),
          ),
        ],
      ),
    );
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool _create = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  String _mapError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return S.t('البريد الإلكتروني مش صح', 'That email is not valid');
        case 'user-not-found':
          return S.t('مفيش حساب بالبريد ده', 'No account with that email');
        case 'wrong-password':
        case 'invalid-credential':
          return S.t('كلمة السر غلط', 'Wrong password');
        case 'email-already-in-use':
          return S.t('البريد ده متسجل قبل كده', 'That email is already registered');
        case 'weak-password':
          return S.t('كلمة السر ضعيفة، 6 حروف على الأقل', 'Password too weak, 6+ characters');
        case 'network-request-failed':
          return S.t('مفيش نت، جرب تاني', 'No connection, try again');
        case 'too-many-requests':
          return S.t('محاولات كتير، استنى شوية', 'Too many attempts, wait a bit');
      }
      return e.message ?? S.t('حصل خطأ', 'Something went wrong');
    }
    return S.t('حصل خطأ، جرب تاني', 'Something went wrong, try again');
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final pass = _pass.text;
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = S.t('اكتب بريد إلكتروني صحيح', 'Enter a valid email'));
      return;
    }
    if (pass.length < 6) {
      setState(() => _error = S.t('كلمة السر 6 حروف على الأقل', 'Password must be 6+ characters'));
      return;
    }
    if (!AppState.I.firebaseReady) {
      setState(() => _error = S.t('الاتصال بالسيرفر مش جاهز', 'Server connection is not ready'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_create) {
        await AppState.I.signUp(email, pass);
      } else {
        await AppState.I.signIn(email, pass);
      }
    } catch (e) {
      if (mounted) setState(() => _error = _mapError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
            children: [
              const SizedBox(height: 4),
              const Align(
                alignment: AlignmentDirectional.centerEnd,
                child: LangToggle(),
              ),
              const SizedBox(height: 10),
              Center(
                child: SizedBox(
                  height: 300,
                  child: Image.asset('assets/img/brand_transparent.png', fit: BoxFit.contain),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                S.t('21 نادي · دوري وكأس وسوبر · 685 لاعب',
                    '21 clubs · league, cup and super cup · 685 players'),
                textAlign: TextAlign.center,
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
              ),
              const SizedBox(height: 18),
              _googleButton(),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Expanded(child: Divider(color: C.line, height: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(S.t('أو بالبريد', 'or with email'),
                        style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                  ),
                  const Expanded(child: Divider(color: C.line, height: 1)),
                ],
              ),
              const SizedBox(height: 18),
              _field(
                controller: _email,
                hint: S.t('البريد الإلكتروني', 'Email'),
                icon: Icons.mail_outline,
                keyboard: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              _field(
                controller: _pass,
                hint: S.t('كلمة السر', 'Password'),
                icon: Icons.lock_outline,
                obscure: true,
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!,
                      style: ts(size: 15, weight: FontWeight.w600, color: C.red)),
                ),
              const SizedBox(height: 14),
              GoldButton(
                label: _busy
                    ? S.t('...', '...')
                    : (_create
                        ? S.t('إنشاء حساب', 'Create account')
                        : S.t('تسجيل الدخول', 'Sign in')),
                onTap: _busy ? null : _submit,
                enabled: !_busy,
              ),
              const SizedBox(height: 14),
              Center(
                child: TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _create = !_create;
                            _error = null;
                          }),
                  child: Text(
                    _create
                        ? S.t('عندك حساب؟ سجّل الدخول', 'Have an account? Sign in')
                        : S.t('مفيش حساب؟ اعمل واحد', 'No account? Create one'),
                    style: ts(size: 15, weight: FontWeight.w700, color: C.accent),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                S.t('بالدخول أنت موافق على الشروط والأحكام وسياسة الخصوصية',
                    'By signing in you agree to the Terms and Privacy Policy'),
                textAlign: TextAlign.center,
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _googleBusy = false;

  Future<void> _google() async {
    setState(() {
      _googleBusy = true;
      _error = null;
    });
    try {
      final ok = await AppState.I.signInWithGoogle();
      if (!ok) return;
    } on PlatformException catch (e) {
      // The manager closed the Google sheet: nothing to report.
      if (e.code == 'sign_in_canceled' || e.code == 'canceled') return;
      if (mounted) {
        setState(() => _error = S.t(
            'مش قادر أدخل بجوجل. جرّب تاني.',
            'Google sign-in did not go through. Try again.'));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = _mapError(e));
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Widget _googleButton() {
    return SizedBox(
      height: 54,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: (_busy || _googleBusy) ? null : _google,
          child: Center(
            child: _googleBusy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(S.t('الدخول بجوجل', 'Continue with Google'),
                          style: ts(
                              size: 17,
                              weight: FontWeight.w700,
                              color: const Color(0xFF1B1B1B))),
                      const SizedBox(width: 12),
                      Text('G',
                          style: ts(
                              size: 22,
                              weight: FontWeight.w900,
                              color: const Color(0xFF4285F4))),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboard,
    bool obscure = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      style: ts(size: 16, weight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: ts(size: 16, weight: FontWeight.w400, color: C.muted),
        prefixIcon: Icon(icon, color: C.muted, size: 20),
        filled: true,
        fillColor: C.surface.withValues(alpha: 0.9),
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: C.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: C.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: C.accent),
        ),
      ),
    );
  }
}

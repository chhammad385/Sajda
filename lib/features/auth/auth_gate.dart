import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import 'auth_screen.dart';
import 'account_data_scope.dart';

class AuthGate extends StatefulWidget {
  final Widget child;
  const AuthGate({super.key, required this.child});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<void> _initialization = AuthService.initialize();

  Widget _withOverlay(Widget screen) {
    return Overlay(
      initialEntries: [
        OverlayEntry(builder: (context) => screen),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _initialization,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _withOverlay(
          Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Unable to connect to Firebase'),
                      const SizedBox(height: 12),
                      const Text(
                        'Check your connection and Firebase Android configuration, then try again.',
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          _initialization = AuthService.initialize();
                        }),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return _withOverlay(
          const Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      }
      return StreamBuilder<User?>(
        initialData: FirebaseAuth.instance.currentUser,
        stream: FirebaseAuth.instance.idTokenChanges(),
        builder: (context, auth) {
          if (auth.hasError) {
            return _withOverlay(
              const Scaffold(
                body: Center(
                  child: Text(
                    'Unable to load your account. Please restart Sajda.',
                  ),
                ),
              ),
            );
          }
          final user = auth.data;
          if (user == null) return _withOverlay(const AuthScreen());
          if (!user.emailVerified &&
              user.providerData.any((p) => p.providerId == 'password')) {
            return _withOverlay(const VerifyEmailScreen());
          }
          return AccountDataScope(
            key: ValueKey(user.uid),
            uid: user.uid,
            child: widget.child,
          );
        },
      );
    },
  );
}

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});
  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _busy = false;
  String? _message;

  Future<void> _reload() async {
    setState(() => _busy = true);
    final user = FirebaseAuth.instance.currentUser;
    await user?.reload();
    await user?.getIdToken(true);
    if (mounted) {
      setState(() {
        _busy = false;
        _message = FirebaseAuth.instance.currentUser?.emailVerified == true
            ? 'Email verified. Opening your dashboard…'
            : 'Your email is not verified yet. Open the verification link, then try again.';
      });
    }
    if (mounted && FirebaseAuth.instance.currentUser?.emailVerified == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email verified. Opening your dashboard…'),
        ),
      );
    }
  }

  Future<void> _resend() async {
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.currentUser?.sendEmailVerification();
      if (mounted) setState(() => _message = 'Verification email sent again.');
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(
          () => _message = e.code == 'too-many-requests'
              ? 'Please wait before requesting another email.'
              : 'Unable to send the email. Try again later.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.mark_email_unread_outlined, size: 56),
                const SizedBox(height: 20),
                Text(
                  'Verify your email',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'We sent a verification link to ${FirebaseAuth.instance.currentUser?.email ?? 'your email'}. Verify it before opening your dashboard.',
                  textAlign: TextAlign.center,
                ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(_message!, textAlign: TextAlign.center),
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy ? null : _reload,
                  child: Text(_busy ? 'Please wait…' : 'I verified my email'),
                ),
                TextButton(
                  onPressed: _busy ? null : _resend,
                  child: const Text('Resend verification email'),
                ),
                TextButton(
                  onPressed: _busy ? null : AuthService.signOut,
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

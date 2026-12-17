import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config.dart';
import '../core/theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  bool createAccount = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final emailValue = email.text.trim();
    final passwordValue = password.text;

    if (!AppConfig.supabaseConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configure Supabase URL and publishable key to enable email sign-in.'),
        ),
      );
      return;
    }

    if (emailValue.isEmpty || !emailValue.contains('@') || passwordValue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid email address and password.')),
      );
      return;
    }

    if (createAccount && passwordValue.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your password must be at least 6 characters.')),
      );
      return;
    }

    setState(() => busy = true);
    try {
      if (createAccount) {
        await Supabase.instance.client.auth.signUp(
          email: emailValue,
          password: passwordValue,
        );
      } else {
        await Supabase.instance.client.auth.signInWithPassword(
          email: emailValue,
          password: passwordValue,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            createAccount
                ? 'Account request submitted. Check your email if confirmation is enabled.'
                : 'Signed in successfully.',
          ),
        ),
      );
      if (!createAccount) Navigator.of(context).pop();
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              padding: const EdgeInsets.all(24),
              shrinkWrap: true,
              children: [
                const Icon(
                  Icons.sports_bowling,
                  size: 56,
                  color: StrikePotTheme.green,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Welcome to StrikePot',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: password,
                  obscureText: true,
                  autofillHints: createAccount
                      ? const [AutofillHints.newPassword]
                      : const [AutofillHints.password],
                  decoration: const InputDecoration(labelText: 'Password'),
                  onSubmitted: (_) => busy ? null : submit(),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: busy ? null : submit,
                  child: Text(
                    busy
                        ? 'Please wait…'
                        : (createAccount ? 'Create account' : 'Sign in'),
                  ),
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() => createAccount = !createAccount),
                  child: Text(
                    createAccount
                        ? 'Already have an account? Sign in'
                        : 'New to StrikePot? Create an account',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

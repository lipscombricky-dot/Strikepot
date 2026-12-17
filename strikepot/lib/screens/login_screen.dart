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
  bool busy = false;\n  bool createAccount = false;

  Future<void> submit() async {
    if (!AppConfig.supabaseConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Configure Supabase URL and anon key to enable email sign-in.')));
      return;
    }
    setState(() => busy = true);
    try {
      if (createAccount) {
        await Supabase.instance.client.auth.signUp(
          email: email.text.trim(),
          password: password.text,
        );
      } else {
        await Supabase.instance.client.auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(createAccount
              ? 'Account request submitted. Check your email if confirmation is enabled.'
              : 'Signed in successfully.'),
        ));
        if (!createAccount) Navigator.pop(context);
      }
    } on AuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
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
        child: ListView(padding: const EdgeInsets.all(24), shrinkWrap: true, children: [
          const Icon(Icons.sports_bowling, size: 56, color: StrikePotTheme.green),
          const SizedBox(height: 12),
          const Text('Welcome to StrikePot', textAlign: TextAlign.center, style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 24),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
          const SizedBox(height: 12),
          TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
          const SizedBox(height: 18),
          FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'Please wait…' : (createAccount ? 'Create account' : 'Sign in'))),
          TextButton(
            onPressed: busy ? null : () => setState(() => createAccount = !createAccount),
            child: Text(createAccount ? 'Already have an account? Sign in' : 'New to StrikePot? Create an account'),
          ),
        ]),
      ),
    ),
  );
}

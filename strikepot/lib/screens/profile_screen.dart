import 'package:flutter/material.dart';
import '../core/config.dart';
import '../core/theme.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(22), children: [
      const Text('PROFILE', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
      const SizedBox(height: 18),
      const Card(child: ListTile(
        leading: CircleAvatar(backgroundColor: Color(0x263ADE80), child: Icon(Icons.person, color: StrikePotTheme.green)),
        title: Text('StrikePot Demo Organizer'),
        subtitle: Text('Local demo account'),
      )),
      const SizedBox(height: 12),
      Card(child: ListTile(
        leading: const Icon(Icons.login, color: StrikePotTheme.green),
        title: const Text('Email sign in / create account'),
        subtitle: const Text('Connect this device to your StrikePot cloud account'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen())),
      )),
      Card(child: Column(children: [
        ListTile(
          leading: const Icon(Icons.cloud_outlined),
          title: const Text('Cloud connection'),
          subtitle: Text(AppConfig.supabaseConfigured ? 'Supabase configured' : 'Local demo mode — configure Supabase to enable accounts and shared events'),
        ),
        const Divider(height: 1),
        const ListTile(
          leading: Icon(Icons.security_outlined),
          title: Text('Account security'),
          subtitle: Text('Email/password authentication is available when cloud credentials are configured.'),
        ),
      ])),
      const SizedBox(height: 20),
      const Text('STRIKEPOT MVP · VERSION 1.0.0', textAlign: TextAlign.center, style: TextStyle(color: StrikePotTheme.muted, fontSize: 10, letterSpacing: 1)),
    ]);
  }
}

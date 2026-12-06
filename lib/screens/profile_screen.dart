import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../providers/auth_provider.dart';

/// Versi awal: membaca profil dari Firestore (bukti Firestore berjalan) + logout.
/// TODO (B + C): ubah profil, tema gelap, ukuran teks, hapus cache.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final Stream<Map<String, dynamic>?> _profile;

  @override
  void initState() {
    super.initState();
    _profile = context.read<AuthProvider>().profileStream();
  }

  Future<void> _confirmLogout() async {
    final auth = context.read<AuthProvider>();
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (yes == true) await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          StreamBuilder<Map<String, dynamic>?>(
            stream: _profile,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text(
                    'Gagal membaca profil. Periksa aturan Firestore.');
              }
              final data = snapshot.data;
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(data?['nama']?.toString() ?? 'Memuat profil...'),
                  subtitle: Text(user?.email ?? '-'),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Sumber data'),
            subtitle: Text('${ApiConfig.sourceName}\n${ApiConfig.sourceUrl}'),
            isThreeLine: true,
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

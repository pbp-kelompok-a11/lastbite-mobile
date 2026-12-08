import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../modules/merchant_store/screens/manage_store_page.dart';
import '../../modules/merchant_store/screens/wishlist_page.dart';
import '../services/account_api.dart';
import '../services/auth_service.dart';
import '../widgets/account_ui.dart';
import 'register_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key, this.promptGuest = false});
  final bool promptGuest;

  static void open(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: 'account'),
        builder: (_) => const AccountPage(promptGuest: true),
      ),
    );
  }

  static Future<void> confirmLogout(BuildContext context) async {
    final confirmed = await _showAccountSheet<bool>(
      context,
      title: 'Keluar dari LastBite?',
      message: 'Kamu bisa masuk lagi kapan saja.',
      primary: ('Keluar', true),
      secondary: ('Tetap masuk', false),
    );
    if (context.mounted && confirmed == true) await AuthService.logout(context);
  }

  @override
  State<AccountPage> createState() => _AccountPageState();
}

enum _GuestAction { login, register }

class _AccountPageState extends State<AccountPage> {
  @override
  void initState() {
    super.initState();
    if (widget.promptGuest && !context.read<CookieRequest>().loggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          _promptGuest();
        }
      });
    }
  }

  Future<void> _promptGuest() async {
    final action = await _showAccountSheet<_GuestAction>(
      context,
      title: 'Masuk dulu, yuk',
      message:
          'Masuk untuk menyimpan favorit, memesan paket, atau ikut berdiskusi.',
      primary: ('Masuk', _GuestAction.login),
      secondary: ('Buat akun', _GuestAction.register),
    );
    if (!mounted || action == null) return;
    if (action == _GuestAction.login) {
      AuthService.openLogin(context);
      return;
    }
    final result = await Navigator.of(context).push<RegistrationResult>(
      MaterialPageRoute(
        builder: (_) => RegisterPage(
          onExistingAccount: () => AuthService.openLogin(context),
        ),
      ),
    );
    if (mounted && result != null) {
      AuthService.openLogin(context, registration: result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    if (!request.loggedIn) {
      return AccountScaffold(
        title: 'Akun',
        children: [
          AccountTile(
            title: 'Pengaturan akun',
            subtitle: 'Profil dan akses LastBite',
            icon: Icons.person_outline,
            onTap: _promptGuest,
          ),
        ],
      );
    }

    final username = AuthService.username(request);
    final name = AuthService.displayName(request);
    final initials = name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .join();
    final merchant = request.jsonData['role'] == 'merchant';
    final role = merchant ? 'Merchant' : 'Customer';
    return AccountScaffold(
      title: 'Akun saya',
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: AccountStyle.tint,
              borderRadius: BorderRadius.circular(17)),
          child: Column(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: AccountStyle.ink,
                foregroundColor: Colors.white,
                child: Text(initials,
                    style: const TextStyle(
                        fontSize: 23, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 7),
              Text(name,
                  textAlign: TextAlign.center,
                  style: AccountStyle.heading.copyWith(fontSize: 24)),
              const SizedBox(height: 5),
              Text('@$username · $role',
                  textAlign: TextAlign.center,
                  style: AccountStyle.body.copyWith(color: AccountStyle.muted)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AccountTile(
          title: 'Edit profil',
          subtitle: 'Nama, username, dan email',
          icon: Icons.person_outline,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const _EditProfilePage()),
          ),
        ),
        AccountTile(
          title: merchant ? 'Kelola toko' : 'Wishlist',
          subtitle: merchant ? 'Profil tokomu' : 'Toko favorit yang tersimpan',
          icon: merchant ? Icons.storefront_outlined : Icons.favorite_border,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
                builder: (_) =>
                    merchant ? const ManageStorePage() : const WishlistPage()),
          ),
        ),
        AccountTile(
          title: 'Keluar',
          subtitle: 'Akhiri sesi di perangkat ini',
          icon: Icons.logout,
          onTap: () => AccountPage.confirmLogout(context),
        ),
      ],
    );
  }
}

Future<T?> _showAccountSheet<T>(
  BuildContext context, {
  required String title,
  required String message,
  required (String, T) primary,
  required (String, T) secondary,
}) =>
    showModalBottomSheet<T>(
      context: context,
      backgroundColor: AccountStyle.cream,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: AccountStyle.width),
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              AccountStyle.gutter, 0, AccountStyle.gutter, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: AccountStyle.heading.copyWith(fontSize: 30)),
              const SizedBox(height: 10),
              Text(message,
                  style: AccountStyle.body.copyWith(color: AccountStyle.muted)),
              const SizedBox(height: 14),
              AccountButton(primary.$1,
                  onPressed: () => Navigator.of(context).pop(primary.$2)),
              const SizedBox(height: 10),
              AccountButton(secondary.$1,
                  secondary: true,
                  onPressed: () => Navigator.of(context).pop(secondary.$2)),
            ],
          ),
        ),
      ),
    );

class _EditProfilePage extends StatefulWidget {
  const _EditProfilePage();

  @override
  State<_EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<_EditProfilePage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _email;
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final profile = context.read<CookieRequest>().jsonData;
    _name = TextEditingController(text: profile['nama_lengkap'] as String?);
    _username = TextEditingController(text: profile['username'] as String?);
    _email = TextEditingController(text: profile['email'] as String?);
  }

  @override
  void dispose() {
    for (final controller in [_name, _username, _email, _password]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final request = context.read<CookieRequest>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final profile = await AccountApi(request).updateProfile({
        'full_name': _name.text.trim(),
        'username': _username.text.trim(),
        'email': _email.text.trim(),
        'current_password': _password.text,
      });
      AuthService.updateProfile(request, profile);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil berhasil diperbarui.')));
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) setState(() => _error = accountError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: AccountScaffold(
          title: 'Edit profil',
          subtitle: 'Konfirmasi kata sandi saat ini untuk menyimpan.',
          busy: _busy,
          action:
              AccountButton('Simpan perubahan', onPressed: _save, busy: _busy),
          children: [
            AccountField(
                label: 'Nama lengkap',
                controller: _name,
                required: false,
                enabled: !_busy),
            AccountField(
                label: 'Username', controller: _username, enabled: !_busy),
            AccountField(
                label: 'Email',
                controller: _email,
                email: true,
                required: false,
                enabled: !_busy),
            AccountField(
                label: 'Kata sandi saat ini',
                controller: _password,
                password: true,
                enabled: !_busy,
                autofillHints: const [AutofillHints.password]),
            if (_error case final message?)
              Text(message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ),
      );
}

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../services/account_api.dart';
import '../widgets/account_ui.dart';

enum AccountRole {
  customer('Customer', 'Temukan dan reservasi makanan surplus.',
      Icons.shopping_bag_outlined),
  merchant('Merchant', 'Kelola toko dan tawarkan paket surplus.',
      Icons.storefront_outlined);

  const AccountRole(this.label, this.description, this.icon);
  final String label;
  final String description;
  final IconData icon;
}

typedef RegistrationResult = ({String username, AccountRole role});

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.onExistingAccount});

  final VoidCallback? onExistingAccount;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  AccountRole? _role;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_username, _name, _email, _password, _confirm]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit(AccountRole role) async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final username = _username.text.trim();
      await AccountApi(context.read<CookieRequest>()).register({
        'username': username,
        'nama_lengkap': _name.text.trim(),
        'email': _email.text.trim(),
        'password1': _password.text,
        'password2': _confirm.text,
        'role': role.name,
      });
      if (mounted) Navigator.of(context).pop((username: username, role: role));
    } catch (error) {
      if (mounted) setState(() => _error = accountError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = _role;
    if (role == null) {
      return AccountScaffold(
        title: 'Buat akun',
        subtitle: 'Pilih cara kamu ingin menggunakan LastBite.',
        children: [
          for (final option in AccountRole.values)
            AccountTile(
              title: option.label,
              subtitle: option.description,
              icon: option.icon,
              onTap: () => setState(() {
                _role = option;
                _error = null;
              }),
            ),
          AccountLink('Sudah punya akun? Masuk', onTap: () {
            Navigator.of(context).pop();
            widget.onExistingAccount?.call();
          }),
        ],
      );
    }
    return AutofillGroup(
      child: Form(
        key: _form,
        child: AccountScaffold(
          title: 'Daftar sebagai ${role.label}',
          subtitle: role == AccountRole.customer
              ? 'Mulai selamatkan makanan di sekitarmu.'
              : 'Profil toko bisa dibuat setelah masuk.',
          busy: _busy,
          action: AccountButton('Buat akun',
              onPressed: () => _submit(role), busy: _busy),
          children: [
            AccountField(
                label: 'Username',
                controller: _username,
                enabled: !_busy,
                autofillHints: const [AutofillHints.newUsername]),
            AccountField(
                label: 'Nama lengkap · opsional',
                controller: _name,
                required: false,
                enabled: !_busy,
                autofillHints: const [AutofillHints.name]),
            AccountField(
                label: 'Email · opsional',
                controller: _email,
                email: true,
                required: false,
                enabled: !_busy,
                autofillHints: const [AutofillHints.email]),
            AccountField(
                label: 'Kata sandi',
                controller: _password,
                password: true,
                enabled: !_busy,
                autofillHints: const [AutofillHints.newPassword]),
            AccountField(
              label: 'Konfirmasi kata sandi',
              controller: _confirm,
              password: true,
              enabled: !_busy,
              validator: (value) => value == _password.text
                  ? null
                  : 'Konfirmasi kata sandi tidak sama',
            ),
            if (_error case final error?)
              Text(error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            AccountLink('Ganti peran',
                onTap: _busy ? null : () => setState(() => _role = null)),
          ],
        ),
      ),
    );
  }
}

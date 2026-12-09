import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../widgets/app_header.dart';

abstract final class AccountStyle {
  static const ink = AppTheme.inkColor;
  static const action = AppTheme.seedColor;
  static const muted = AppTheme.muted;
  static const cream = AppTheme.creamBackground;
  static const line = AppTheme.borderColor;
  static const tint = AppTheme.tint;
  static const width = 520.0;
  static const gutter = 20.0;

  static const body = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    color: ink,
    fontSize: 13,
    height: 1.4,
  );
  static const heading = TextStyle(
    fontFamily: 'DM Serif Display',
    color: ink,
    fontSize: 36,
    height: 1.12,
  );
}

class AccountScaffold extends StatelessWidget {
  const AccountScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.action,
    this.busy = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? action;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: AccountStyle.cream,
        appBar: AppHeader(
          title: 'Akun',
          enabled: !busy,
          showAccount: false,
          actions: [
            ExcludeSemantics(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AccountStyle.tint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.person_outline,
                    color: AccountStyle.ink, size: 21),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: action == null,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AccountStyle.width),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                    AccountStyle.gutter, 20, AccountStyle.gutter, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AccountStyle.tint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(title, style: AccountStyle.heading),
                        ),
                        if (subtitle case final value?) ...[
                          const SizedBox(height: 8),
                          Text(value,
                              style: AccountStyle.body
                                  .copyWith(color: AccountStyle.muted)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ...children,
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: action == null
            ? null
            : Padding(
                padding: EdgeInsets.only(
                    bottom: MediaQuery.viewInsetsOf(context).bottom),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                      color: AccountStyle.cream,
                      border:
                          Border(top: BorderSide(color: AccountStyle.line))),
                  child: SafeArea(
                    top: false,
                    child: Align(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(maxWidth: AccountStyle.width),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                              AccountStyle.gutter, 10, AccountStyle.gutter, 12),
                          child: action!,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class AccountButton extends StatelessWidget {
  const AccountButton(this.label,
      {super.key,
      required this.onPressed,
      this.secondary = false,
      this.busy = false});

  final String label;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool busy;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: busy ? null : onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 52),
            backgroundColor:
                secondary ? AccountStyle.tint : AccountStyle.action,
            foregroundColor: secondary ? AccountStyle.ink : Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: AccountStyle.body.copyWith(fontWeight: FontWeight.w700),
          ),
          child: busy
              ? const SizedBox.square(
                  dimension: 19,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Text(label),
        ),
      );
}

class AccountField extends StatefulWidget {
  const AccountField({
    super.key,
    required this.label,
    required this.controller,
    this.required = true,
    this.password = false,
    this.email = false,
    this.enabled = true,
    this.validator,
    this.autofillHints,
  });

  final String label;
  final TextEditingController controller;
  final bool required;
  final bool password;
  final bool email;
  final bool enabled;
  final FormFieldValidator<String>? validator;
  final Iterable<String>? autofillHints;

  @override
  State<AccountField> createState() => _AccountFieldState();
}

class _AccountFieldState extends State<AccountField> {
  bool _showPassword = false;

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: AccountStyle.line),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(widget.label,
                style: AccountStyle.body.copyWith(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 6),
          Semantics(
            label: widget.label,
            child: TextFormField(
              controller: widget.controller,
              enabled: widget.enabled,
              obscureText: widget.password && !_showPassword,
              keyboardType: widget.email ? TextInputType.emailAddress : null,
              textInputAction: TextInputAction.next,
              autofillHints: widget.autofillHints,
              autocorrect: !widget.password,
              style: AccountStyle.body,
              decoration: InputDecoration(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                fillColor: Colors.white,
                filled: true,
                border: border,
                enabledBorder: border,
                focusedBorder: border.copyWith(
                    borderSide: const BorderSide(color: AccountStyle.action)),
                suffixIcon: widget.password
                    ? IconButton(
                        tooltip: _showPassword
                            ? 'Sembunyikan kata sandi'
                            : 'Tampilkan kata sandi',
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                        icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 19),
                      )
                    : null,
              ),
              validator: (value) {
                if (widget.required &&
                    (widget.password ? value ?? '' : value?.trim() ?? '')
                        .isEmpty) {
                  return '${widget.label} wajib diisi';
                }
                final email = value?.trim() ?? '';
                if (widget.email &&
                    email.isNotEmpty &&
                    !RegExp(r'^\S+@\S+\.\S+$').hasMatch(email)) {
                  return 'Masukkan alamat email yang valid';
                }
                return widget.validator?.call(value);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class AccountLink extends StatelessWidget {
  const AccountLink(this.label, {super.key, required this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: AccountStyle.action,
          padding: const EdgeInsets.symmetric(vertical: 12),
          textStyle: AccountStyle.body.copyWith(fontWeight: FontWeight.w700),
        ),
        child: Row(children: [
          Expanded(child: Text(label)),
          const Icon(Icons.chevron_right, size: 18),
        ]),
      );
}

class AccountTile extends StatelessWidget {
  const AccountTile(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.icon,
      required this.onTap});
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
              side: const BorderSide(color: AccountStyle.line)),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                  color: AccountStyle.tint,
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: AccountStyle.ink, size: 21),
            ),
            title: Text(title,
                style: AccountStyle.body
                    .copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
            subtitle: Text(subtitle,
                style: AccountStyle.body
                    .copyWith(color: AccountStyle.muted, fontSize: 12)),
            trailing: const Icon(Icons.chevron_right,
                size: 18, color: AccountStyle.muted),
            onTap: onTap,
          ),
        ),
      );
}

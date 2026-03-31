import 'package:electradesk/features/auth/data/services/security_service.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';
import 'package:electradesk/core/security/password_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/user_management_repository.dart';

class UsersPage extends ConsumerStatefulWidget {
  const UsersPage({super.key});

  @override
  ConsumerState<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends ConsumerState<UsersPage> {
  final _repo = UserManagementRepository();
  final _security = const SecurityService();

  bool _loading = true;
  String? _error;
  List<UserAdminRow> _users = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _repo.listUsers();
      if (!mounted) return;
      setState(() => _users = items);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreateDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController();
    final positionCtrl = TextEditingController(text: 'Administrateur');
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final loginCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    var role = 'ADMIN';
    var active = true;
    final formKey = GlobalKey<FormState>();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.manageUsers),
        content: SizedBox(
          width: 560,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppTextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(labelText: l10n.adminName),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
                  ),
                  const SizedBox(height: 8),
                  AppTextField(
                    controller: positionCtrl,
                    decoration: InputDecoration(labelText: l10n.position),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
                  ),
                  const SizedBox(height: 8),
                  AppTextField(
                    controller: phoneCtrl,
                    decoration: InputDecoration(labelText: l10n.phone),
                  ),
                  const SizedBox(height: 8),
                  AppTextField(
                    controller: emailCtrl,
                    decoration: InputDecoration(labelText: l10n.email),
                  ),
                  const SizedBox(height: 8),
                  AppTextField(
                    controller: loginCtrl,
                    decoration: InputDecoration(labelText: l10n.loginId),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
                  ),
                  const SizedBox(height: 8),
                  AppTextField(
                    controller: passwordCtrl,
                    decoration: InputDecoration(labelText: l10n.password),
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    validator: (v) =>
                        (v == null || !PasswordPolicy.validate(v).ok)
                            ? l10n.minChars
                            : null,
                  ),
                  const SizedBox(height: 8),
                  StatefulBuilder(
                    builder: (ctx, setState) => DropdownButtonFormField<String>(
                      key: ValueKey<String>(role),
                      initialValue: role,
                      decoration: InputDecoration(labelText: l10n.role),
                      items: const [
                        DropdownMenuItem(value: 'MASTER', child: Text('MASTER')),
                        DropdownMenuItem(value: 'ADMIN', child: Text('ADMIN')),
                        DropdownMenuItem(value: 'CAISSIER', child: Text('CAISSIER')),
                        DropdownMenuItem(value: 'VENDEUR', child: Text('VENDEUR')),
                        DropdownMenuItem(value: 'COMPTABLE', child: Text('COMPTABLE')),
                      ],
                      onChanged: (v) => setState(() => role = v ?? 'ADMIN'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  StatefulBuilder(
                    builder: (ctx, setState) => SwitchListTile(
                      title: Text(l10n.active),
                      value: active,
                      onChanged: (v) => setState(() => active = v),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton.icon(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final req = CreateUserRequest(
                name: nameCtrl.text.trim(),
                position: positionCtrl.text.trim(),
                phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                email: emailCtrl.text.trim().isEmpty ? null : emailCtrl.text.trim(),
                login: loginCtrl.text.trim(),
                passwordHash: _security.hashPassword(passwordCtrl.text),
                role: role,
              );
              final id = await _repo.createUser(req);
              if (id == null) {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('${l10n.error}: ${l10n.invalidNumber}')),
                );
                return;
              }
              if (active == false) {
                await _repo.updateUser(UpdateUserRequest(userId: id, isActive: false));
              }
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop(true);
            },
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.save),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    positionCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    loginCtrl.dispose();
    passwordCtrl.dispose();

    if (created == true) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.success)),
      );
    }
  }

  Future<void> _deleteUser(UserAdminRow user) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete),
        content: Text(l10n.deleteUserConfirm(user.employeeName)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (!mounted) return;

    final current = ref.read(authNotifierProvider).valueOrNull;
    if (current != null && current.id == user.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.forbidden)),
      );
      return;
    }

    final deleted = await _repo.deleteUser(user.id);
    if (!mounted) return;
    if (deleted) {
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.error}: ${l10n.invalidNumber}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AppScaffold(
      title: l10n.manageUsers,
      actions: [
        IconButton(
          tooltip: l10n.refresh,
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh_rounded),
        ),
        IconButton(
          tooltip: l10n.manageUsers,
          onPressed: _loading ? null : _openCreateDialog,
          icon: const Icon(Icons.person_add_alt_1_rounded),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('${l10n.error}: $_error'))
              : ListView.separated(
                  itemCount: _users.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final u = _users[i];
                    final subtitle = '${u.role} • ${u.employeePosition}';
                    final statusColor = u.isActive ? Colors.green : Colors.red;
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          (u.employeeName.isNotEmpty ? u.employeeName[0] : '?')
                              .toUpperCase(),
                        ),
                      ),
                      title: Text(u.employeeName),
                      subtitle: Text(subtitle),
                      trailing: Wrap(
                        spacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Chip(
                            label: Text(u.isActive ? l10n.active : l10n.inactive),
                            backgroundColor: statusColor.withValues(alpha: 0.12),
                            labelStyle: TextStyle(color: statusColor),
                            side: BorderSide(color: statusColor.withValues(alpha: 0.25)),
                          ),
                          IconButton(
                            tooltip: l10n.delete,
                            onPressed: () => _deleteUser(u),
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}


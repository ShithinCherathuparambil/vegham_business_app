import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/validation/validators.dart';
import '../../../../core/widgets/vegham_widgets.dart';
import '../cubit/auth_cubit.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key, this.isForced = false});

  static const route = '/change-password';
  final bool isForced;

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _isSubmitting = true;
    (context as Element).markNeedsBuild();

    try {
      await context.read<AuthCubit>().changePassword(
            oldPassword: _oldCtrl.text,
            newPassword: _newCtrl.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated successfully')),
      );
      if (!widget.isForced) {
        context.pop();
      }
    } catch (e) {
      if (!mounted) return;
      _isSubmitting = false;
      (context as Element).markNeedsBuild();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isForced ? 'Password Update Required' : 'Change Password',
        ),
        automaticallyImplyLeading: !widget.isForced,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.isForced) ...[
                      const Text(
                        'Your account requires a password change before continuing.',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _oldCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Current password',
                      ),
                      validator: (v) =>
                          AppValidators.requiredField(v, 'Current password'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _newCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'New password',
                      ),
                      validator: AppValidators.password,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirmCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirm new password',
                      ),
                      validator: (v) =>
                          AppValidators.confirmPassword(v, _newCtrl.text),
                    ),
                    const SizedBox(height: 24),
                    AsyncSubmitButton(
                      label: 'Update Password',
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

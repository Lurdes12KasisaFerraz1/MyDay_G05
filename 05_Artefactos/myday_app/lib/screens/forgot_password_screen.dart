import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../utils/app_exception.dart';
import '../utils/messages.dart';
import '../utils/validators.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/gradient_button.dart';

/// Recuperação da palavra-passe: o email da conta e a nova palavra-passe.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool _validateForm() {
    if (_formKey.currentState!.validate()) return true;
    setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
    showInvalidFormAlert(context);
    return false;
  }

  Future<void> _resetPassword() async {
    if (_isLoading || !_validateForm()) return;
    setState(() => _isLoading = true);
    try {
      await widget.authController
          .resetPassword(_emailController.text, _passwordController.text);
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _isLoading = false);
        await showErrorAlert(context, error);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _isLoading = false);

    await showAlert(
      context,
      title: 'Palavra-passe alterada',
      message:
          'A conta está desbloqueada. Já podes entrar com a nova palavra-passe.',
      isError: false,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidate,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                const AuthHeader(
                  icon: Icons.lock_reset_rounded,
                  title: 'Recuperar palavra-passe',
                  subtitle:
                      'Escreve o email da tua conta e escolhe a nova palavra-passe.',
                ),
                const SizedBox(height: 24),
                AppTextField(
                  label: 'Email',
                  hint: 'nome@myday.pt',
                  icon: Icons.mail_outline_rounded,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  isRequired: true,
                  validator: Validators.email,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Nova palavra-passe',
                  hint: 'Pelo menos 8 caracteres',
                  icon: Icons.lock_outline_rounded,
                  controller: _passwordController,
                  isPassword: true,
                  isRequired: true,
                  validator: Validators.password,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Confirmar palavra-passe',
                  hint: 'Repete a palavra-passe',
                  icon: Icons.lock_outline_rounded,
                  controller: _confirmController,
                  isPassword: true,
                  isRequired: true,
                  validator: (value) => Validators.confirmPassword(
                      value, _passwordController.text),
                ),
                const SizedBox(height: 20),
                GradientButton(
                    label: 'Mudar palavra-passe',
                    showArrow: true,
                    isLoading: _isLoading,
                    onPressed: _resetPassword),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

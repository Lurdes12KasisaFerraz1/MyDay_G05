import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_images.dart';
import '../utils/app_routes.dart';
import '../utils/messages.dart';
import '../utils/validators.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text.dart';
import '../widgets/app_text_field.dart';
import '../widgets/footer_link.dart';
import '../widgets/gradient_button.dart';
import '../widgets/photo_header.dart';
import '../widgets/round_icon_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  /// Conta de administração dos dados de exemplo (README principal).
  static const String _adminEmail = 'carlasebastiao@myday.pt';

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  /// Desmarcada por defeito: só com ela marcada a sessão fica guardada no
  /// telemóvel e a app entra sozinha da próxima vez.
  bool _keepSession = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      showInvalidFormAlert(context);
      return;
    }

    setState(() => _isLoading = true);
    try {
      // A palavra-passe é confirmada pela API na base de dados. O
      // administrador vai para o painel dele; os estudantes para o Diário.
      final user = await widget.authController.login(
        _emailController.text,
        _passwordController.text,
        keepSession: _keepSession,
      );
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context,
          user.isAdmin ? AppRoutes.admin : AppRoutes.home, (_) => false);
    } on AppException catch (error) {
      _passwordController.clear();
      if (mounted) showErrorAlert(context, error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _continueAsGuest() {
    widget.authController.continueAsGuest();
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
  }

  /// Atalho do mockup: preenche o email da administradora; falta só a palavra-passe.
  void _fillAdminEmail() {
    setState(() => _emailController.text = _adminEmail);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SingleChildScrollView(
          child: Column(
            children: [
              PhotoHeader(
                imagePath: AppImages.login,
                height: 236,
                alignment: const Alignment(0, -0.4),
                child:
                    _HeaderContent(onBack: () => Navigator.maybePop(context)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _autovalidate,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText('Bem-vindo de volta',
                          style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: 4),
                      const AppText(
                        'Entra para continuar o teu diário.',
                        style: TextStyle(
                            fontSize: 15, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 20),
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
                        label: 'Palavra-passe',
                        hint: 'A tua palavra-passe',
                        icon: Icons.lock_outline_rounded,
                        controller: _passwordController,
                        isPassword: true,
                        isRequired: true,
                        validator: (value) => Validators.requiredField(
                            value, 'Escreve a tua palavra-passe'),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Checkbox(
                            value: _keepSession,
                            activeColor: AppColors.primary,
                            onChanged: (value) =>
                                setState(() => _keepSession = value ?? false),
                          ),
                          const Expanded(
                            child: AppText(
                              'Manter sessão iniciada',
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(
                                context, AppRoutes.forgotPassword),
                            child: const AppText(
                              'Esqueceste-te?',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.link),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GradientButton(
                          label: 'Entrar',
                          showArrow: true,
                          isLoading: _isLoading,
                          onPressed: _login),
                      const SizedBox(height: 18),
                      const _Divider(),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _SocialButton(
                              label: 'Google',
                              icon: const _GoogleMark(),
                              onPressed: () => showNotAvailable(
                                  context, 'A entrada com Google'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _SocialButton(
                              label: 'Apple',
                              icon: const Icon(Icons.apple_rounded, size: 24),
                              onPressed: () => showNotAvailable(
                                  context, 'A entrada com Apple'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _ProfilePill(
                              label: 'Convidado', onPressed: _continueAsGuest),
                          const SizedBox(width: 12),
                          _ProfilePill(
                              label: 'Administradora',
                              onPressed: _fillAdminEmail),
                        ],
                      ),
                      const SizedBox(height: 16),
                      FooterLink(
                        text: 'Ainda não tens conta?',
                        action: 'Criar conta',
                        onTap: () => Navigator.pushReplacementNamed(
                            context, AppRoutes.signup),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderContent extends StatelessWidget {
  const _HeaderContent({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RoundIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: 'Voltar',
              onPressed: onBack),
          const Spacer(),
          Row(
            children: [
              Image.asset(AppImages.logoIcon, height: 40),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(AppImages.logoWordmark,
                      height: 19, semanticLabel: 'MyDay'),
                  const SizedBox(height: 4),
                  const AppText(
                    'O teu diário de aprendizagem',
                    style:
                        TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.glassBorder)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: AppText('ou continua com',
              style: TextStyle(fontSize: 12, color: AppColors.textSubtle)),
        ),
        Expanded(child: Divider(color: AppColors.glassBorder)),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton(
      {required this.label, required this.icon, required this.onPressed});

  final String label;
  final Widget icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: icon,
        label: AppText(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: AppColors.glass,
          side: const BorderSide(color: AppColors.glassBorder),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// "G" do Google em azul (sem usar o logótipo oficial).
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return const AppText(
      'G',
      style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.primaryLight),
    );
  }
}

/// Botões pequenos por baixo do Google/Apple: "Convidado" e "Administradora".
class _ProfilePill extends StatelessWidget {
  const _ProfilePill({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.person_outline_rounded, size: 18),
        label: AppText(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          backgroundColor: AppColors.glass,
          side: const BorderSide(color: AppColors.glassBorder),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/messages.dart';
import '../utils/validators.dart';
import 'app_text.dart';
import 'app_text_field.dart';
import 'gradient_button.dart';

// Folhas do Perfil: editar o perfil e mudar a palavra-passe.

/// Abre a folha para mudar o nome, o curso e a instituição.
Future<void> showEditProfileSheet(
    BuildContext context, AuthController authController) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (_) => _EditProfileSheet(authController: authController),
  );
}

/// Abre a folha para mudar a palavra-passe (pede a atual).
Future<void> showChangePasswordSheet(
    BuildContext context, AuthController authController) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (_) => _ChangePasswordSheet(authController: authController),
  );
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.authController});

  final AuthController authController;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController =
      TextEditingController(text: widget.authController.currentUser?.name);
  late final _courseController = TextEditingController(
      text: widget.authController.currentUser?.courseName);
  late final _institutionController = TextEditingController(
      text: widget.authController.currentUser?.institution);
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _courseController.dispose();
    _institutionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await widget.authController.updateProfile(
        name: _nameController.text,
        course: _courseController.text,
        institution: _institutionController.text,
      );
      if (!mounted) return;
      showMessage(context, 'Perfil atualizado.');
      Navigator.pop(context);
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      await showErrorAlert(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      formKey: _formKey,
      title: 'Editar perfil',
      children: [
        AppTextField(
          label: 'Nome',
          hint: 'O teu nome',
          icon: Icons.person_outline_rounded,
          controller: _nameController,
          isRequired: true,
          maxLength: 40,
          validator: (value) =>
              Validators.requiredField(value, 'Escreve o teu nome'),
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Curso',
          hint: 'Ex.: Engenharia Informática',
          icon: Icons.school_outlined,
          controller: _courseController,
          maxLength: 150,
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Instituição',
          hint: 'Ex.: IADE',
          icon: Icons.account_balance_outlined,
          controller: _institutionController,
          maxLength: 150,
        ),
        const SizedBox(height: 20),
        GradientButton(
            label: 'Guardar alterações',
            isLoading: _isSaving,
            onPressed: _save),
      ],
    );
  }
}

class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet({required this.authController});

  final AuthController authController;

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await widget.authController.changePassword(
        current: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;
      showMessage(context, 'Palavra-passe alterada.');
      Navigator.pop(context);
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _currentController.clear();
      await showErrorAlert(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      formKey: _formKey,
      title: 'Mudar palavra-passe',
      children: [
        AppTextField(
          label: 'Palavra-passe atual',
          icon: Icons.lock_outline_rounded,
          controller: _currentController,
          isPassword: true,
          isRequired: true,
          validator: (value) =>
              Validators.requiredField(value, 'Escreve a palavra-passe atual'),
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Nova palavra-passe',
          hint: 'Pelo menos 8 caracteres',
          icon: Icons.lock_reset_rounded,
          controller: _newController,
          isPassword: true,
          isRequired: true,
          validator: Validators.password,
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Confirmar nova palavra-passe',
          icon: Icons.lock_reset_rounded,
          controller: _confirmController,
          isPassword: true,
          isRequired: true,
          validator: (value) =>
              Validators.confirmPassword(value, _newController.text),
        ),
        const SizedBox(height: 20),
        GradientButton(
            label: 'Mudar palavra-passe',
            isLoading: _isSaving,
            onPressed: _save),
      ],
    );
  }
}

/// Moldura comum: sobe com o teclado e mostra o título e o formulário.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame(
      {required this.formKey, required this.title, required this.children});

  final GlobalKey<FormState> formKey;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

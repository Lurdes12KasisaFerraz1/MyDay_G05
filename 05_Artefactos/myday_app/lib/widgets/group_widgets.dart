import 'package:flutter/material.dart';

import '../models/user.dart';
import '../utils/app_colors.dart';
import 'app_text.dart';
import 'app_text_field.dart';
import 'gradient_button.dart';
import 'person_avatar.dart';

// Folhas dos grupos: criar um grupo e escolher quem juntar.

/// Pede o nome e a descrição do grupo novo (ou null se a pessoa cancelar).
/// Com [name] e [description] serve para editar um grupo que já existe.
Future<({String name, String description})?> showNewGroupSheet(
  BuildContext context, {
  String? name,
  String? description,
}) {
  return showModalBottomSheet<({String name, String description})>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (_) =>
        _NewGroupSheet(initialName: name, initialDescription: description),
  );
}

class _NewGroupSheet extends StatefulWidget {
  const _NewGroupSheet({this.initialName, this.initialDescription});

  final String? initialName;
  final String? initialDescription;

  @override
  State<_NewGroupSheet> createState() => _NewGroupSheetState();
}

class _NewGroupSheetState extends State<_NewGroupSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.initialName);
  late final _descriptionController =
      TextEditingController(text: widget.initialDescription);

  bool get _isEditing => widget.initialName != null;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _create() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, (
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim()
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Sobe com o teclado, para os campos ficarem visíveis.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText(_isEditing ? 'Editar grupo' : 'Novo grupo',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Nome',
                  hint: 'Ex.: Estudo de Cálculo',
                  icon: Icons.groups_outlined,
                  controller: _nameController,
                  isRequired: true,
                  maxLength: 100,
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Escreve o nome do grupo'
                      : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Descrição',
                  hint: 'Para que serve o grupo',
                  icon: Icons.notes_rounded,
                  controller: _descriptionController,
                  maxLength: 500,
                ),
                const SizedBox(height: 20),
                GradientButton(
                    label: _isEditing ? 'Guardar alterações' : 'Criar grupo',
                    onPressed: _create),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lista de pessoas para o dono escolher quem juntar ao grupo.
Future<User?> showAddMemberSheet(BuildContext context, List<User> people) {
  return showModalBottomSheet<User>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: AppText('Adicionar membro',
                  style: Theme.of(sheetContext).textTheme.titleLarge),
            ),
            if (people.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: AppText('Já estão todas as pessoas no grupo.',
                    style: TextStyle(color: AppColors.textMuted)),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final person in people)
                      ListTile(
                        leading: PersonAvatar.user(person),
                        title: AppText(
                          person.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                        subtitle: AppText(person.course,
                            style: const TextStyle(color: AppColors.textMuted)),
                        trailing: const Icon(Icons.person_add_alt_1_rounded,
                            color: AppColors.link),
                        onTap: () => Navigator.pop(sheetContext, person),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

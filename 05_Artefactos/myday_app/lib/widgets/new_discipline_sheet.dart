import 'package:flutter/material.dart';

import '../controllers/admin_controller.dart';
import '../utils/app_exception.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import 'app_text.dart';
import 'gradient_button.dart';

/// Folha para o administrador criar uma disciplina (POST /disciplinas).
class NewDisciplineSheet extends StatefulWidget {
  const NewDisciplineSheet({super.key, required this.adminController});

  final AdminController adminController;

  @override
  State<NewDisciplineSheet> createState() => _NewDisciplineSheetState();
}

class _NewDisciplineSheetState extends State<NewDisciplineSheet> {
  final _nameController = TextEditingController();
  final _areaController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await widget.adminController.createDiscipline(
          name: _nameController.text, area: _areaController.text);
      if (mounted) Navigator.pop(context, true);
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _isSaving = false);
        showErrorAlert(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText('Nova disciplina',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          TextField(
            controller: _nameController,
            maxLength: 100,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
                labelText: tr('Nome *'), hintText: tr('Ex.: Física I')),
          ),
          TextField(
            controller: _areaController,
            maxLength: 60,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
                labelText: tr('Área'),
                hintText: tr('Ex.: Informática, Química')),
          ),
          const SizedBox(height: 16),
          GradientButton(
              label: 'Criar disciplina',
              isLoading: _isSaving,
              onPressed: _save),
        ],
      ),
    );
  }
}

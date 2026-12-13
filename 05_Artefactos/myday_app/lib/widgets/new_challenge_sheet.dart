import 'package:flutter/material.dart';

import '../controllers/admin_controller.dart';
import '../utils/app_exception.dart';
import '../utils/date_formatter.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import 'app_text.dart';
import 'gradient_button.dart';

/// Folha para o administrador lançar um desafio novo (título, descrição e datas).
/// Formulário curto para criar um desafio (POST /desafios).
class NewChallengeSheet extends StatefulWidget {
  const NewChallengeSheet({super.key, required this.adminController});

  final AdminController adminController;

  @override
  State<NewChallengeSheet> createState() => _NewChallengeSheetState();
}

class _NewChallengeSheetState extends State<NewChallengeSheet> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  late DateTimeRange _dates = () {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    return DateTimeRange(start: start, end: start.add(const Duration(days: 7)));
  }();
  bool _isSaving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      initialDateRange: _dates,
    );
    if (picked != null) setState(() => _dates = picked);
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await widget.adminController.createChallenge(
        title: _titleController.text,
        description: _descriptionController.text,
        start: _dates.start,
        end: _dates.end,
      );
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
          AppText('Novo desafio',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          TextField(
            controller: _titleController,
            maxLength: 150,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
                labelText: tr('Título *'),
                hintText: tr('Ex.: Janeiro de revisões')),
          ),
          TextField(
            controller: _descriptionController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
                labelText: tr('Descrição'),
                hintText: tr('Ex.: Registar uma nota por dia')),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickDates,
            icon: const Icon(Icons.date_range_rounded),
            label: AppText(DateFormatter.range(_dates.start, _dates.end)),
          ),
          const SizedBox(height: 16),
          GradientButton(
              label: 'Lançar desafio', isLoading: _isSaving, onPressed: _save),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../view_model/budget_view_model.dart';

/// Ouvre le formulaire « Ajouter une dépense ». Renvoie vrai si elle a été enregistrée.
Future<bool?> showAddExpenseSheet(
  BuildContext context,
  BudgetViewModel viewModel,
) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _AddExpenseSheet(viewModel: viewModel),
  );
}

class _AddExpenseSheet extends StatefulWidget {
  const _AddExpenseSheet({required this.viewModel});

  final BudgetViewModel viewModel;

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  final _label = TextEditingController();
  final _amount = TextEditingController();
  late DateTime _day;
  bool _today = true;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _day = widget.viewModel.now.toUtc();
  }

  @override
  void dispose() {
    _label.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final now = widget.viewModel.now.toUtc();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: now.subtract(const Duration(days: 364)),
      lastDate: now,
      locale: const Locale('fr'),
    );
    if (picked == null) return;
    setState(() {
      _day = picked;
      _today = isSameDay(picked, now);
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final label = _label.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final amount = int.tryParse(_amount.text.trim());
    if (label.length < 2) {
      setState(
        () => _error = 'Donnez un nom à la dépense (2 lettres minimum).',
      );
      return;
    }
    if (label.length > 60) {
      setState(() => _error = 'Le nom est trop long (60 caractères maximum).');
      return;
    }
    if (amount == null || amount < 1) {
      setState(() => _error = 'Entrez un montant supérieur à 0.');
      return;
    }

    setState(() {
      _error = null;
      _saving = true;
    });
    final ok = await widget.viewModel.addExpense(
      label: label,
      amount: amount,
      spentOn: _today ? null : _day,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      // Le message reste dans le formulaire ; on le retire de l'écran derrière.
      final message =
          widget.viewModel.error ?? 'La dépense n\'a pas pu être ajoutée.';
      widget.viewModel.clearError();
      setState(() {
        _saving = false;
        _error = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.viewModel.now;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ajouter une dépense',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('expense_label'),
              controller: _label,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Nom (achat de marchandise, transport…)',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('expense_amount'),
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              decoration: const InputDecoration(
                labelText: 'Montant',
                suffixText: 'FCFA',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const ValueKey('expense_day'),
              onPressed: _pickDay,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(formatDayLabel(_day, now: now)),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                key: const ValueKey('expense_error'),
                style: const TextStyle(color: AppColors.debit),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('expense_save'),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }
}

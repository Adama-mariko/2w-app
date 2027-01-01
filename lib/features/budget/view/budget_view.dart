import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/amount_format.dart';
import '../../../core/utils/date_format.dart';
import '../models/budget.dart';
import '../models/expense.dart';
import '../repositories/budget_repository.dart';
import '../view_model/budget_view_model.dart';
import '../widgets/add_expense_sheet.dart';

/// Écran 19 : Budget. Encaissé du jour, de la semaine ou du mois, entrées / dépenses / reste,
/// et le carnet « Mes dépenses » (des notes : elles ne changent pas le solde 2W).
class BudgetView extends StatefulWidget {
  const BudgetView({this.viewModel, super.key});

  final BudgetViewModel? viewModel;

  @override
  State<BudgetView> createState() => _BudgetViewState();
}

class _BudgetViewState extends State<BudgetView> {
  late final BudgetViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ?? BudgetViewModel(repository: sl<BudgetRepository>());
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final saved = await showAddExpenseSheet(context, _viewModel);
    if (saved == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Dépense ajoutée.')));
    }
  }

  Future<void> _confirmDelete(Expense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette dépense ?'),
        content: Text(expense.label),
        actions: [
          TextButton(
            key: const ValueKey('delete_cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            key: const ValueKey('delete_confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.debit),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _viewModel.deleteExpense(expense);
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<BudgetViewModel>(
        builder: (context, vm, _) => Scaffold(
          appBar: AppBar(centerTitle: true, title: const Text('Budget')),
          floatingActionButton: vm.hasLoaded && !vm.hasFailed
              ? FloatingActionButton(
                  key: const ValueKey('add_fab'),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: const CircleBorder(),
                  onPressed: _add,
                  child: const Icon(Icons.add_rounded, size: 30),
                )
              : null,
          body: SafeArea(child: _body(vm)),
        ),
      ),
    );
  }

  Widget _body(BudgetViewModel vm) {
    if (!vm.hasLoaded) return const Center(child: CircularProgressIndicator());
    if (vm.hasFailed) {
      return ListView(
        padding: const EdgeInsets.all(32),
        children: const [
          SizedBox(height: 48),
          Icon(Icons.cloud_off_outlined, size: 56, color: AppColors.textMuted),
          SizedBox(height: 16),
          Text(
            'Budget indisponible',
            key: ValueKey('budget_error'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Vérifiez votre connexion, puis tirez vers le bas pour réessayer.',
            textAlign: TextAlign.center,
            style: TextStyle(height: 1.4, color: AppColors.textSecondary),
          ),
        ],
      );
    }

    final figures = vm.figures;
    final expenses = vm.expenses;
    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        children: [
          _PeriodTabs(viewModel: vm),
          const SizedBox(height: 14),
          _IncomeCard(period: vm.period, figures: figures),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  boxKey: 'stat_income',
                  label: 'Entrées',
                  value: formatFcfaShort(figures.income),
                  color: AppColors.credit,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  boxKey: 'stat_expenses',
                  label: 'Dépenses',
                  value: formatFcfaShort(figures.expenses),
                  color: AppColors.debit,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  boxKey: 'stat_remaining',
                  label: 'Reste',
                  value: figures.remaining < 0
                      ? '−\u00A0${formatFcfaShort(-figures.remaining)}'
                      : formatFcfaShort(figures.remaining),
                  color: figures.remaining < 0
                      ? AppColors.debit
                      : AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Mes dépenses',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              TextButton(
                key: const ValueKey('add_link'),
                onPressed: _add,
                child: const Text(
                  '+ Ajouter',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (vm.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                vm.error!,
                key: const ValueKey('budget_action_error'),
                style: const TextStyle(color: AppColors.debit),
              ),
            ),
          if (expenses.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Aucune dépense notée sur cette période.',
                key: ValueKey('no_expenses'),
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else
            for (final expense in expenses)
              _ExpenseTile(
                expense: expense,
                now: vm.now,
                onDelete: () => _confirmDelete(expense),
              ),
          const SizedBox(height: 12),
          const Text(
            'Les dépenses sont des notes : elles ne modifient pas le solde 2W.',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Jour / Semaine / Mois : pilule grise, choix en orange plein (comme l'historique).
class _PeriodTabs extends StatelessWidget {
  const _PeriodTabs({required this.viewModel});

  final BudgetViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    const labels = {
      BudgetPeriod.day: 'Jour',
      BudgetPeriod.week: 'Semaine',
      BudgetPeriod.month: 'Mois',
    };
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F1F1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final entry in labels.entries)
            Expanded(
              child: GestureDetector(
                key: ValueKey('period_${entry.key.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => viewModel.setPeriod(entry.key),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: viewModel.period == entry.key
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      entry.value,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: viewModel.period == entry.key
                            ? Colors.white
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// La carte noire : « Encaissé aujourd'hui », le montant en orange et le nombre de paiements.
class _IncomeCard extends StatelessWidget {
  const _IncomeCard({required this.period, required this.figures});

  final BudgetPeriod period;
  final PeriodFigures figures;

  String get _title => switch (period) {
    BudgetPeriod.day => "Encaissé aujourd'hui",
    BudgetPeriod.week => 'Encaissé cette semaine',
    BudgetPeriod.month => 'Encaissé ce mois-ci',
  };

  String get _count => switch (figures.incomeCount) {
    0 => 'Aucun paiement reçu',
    1 => '1 paiement reçu',
    final n => '$n paiements reçus',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _title,
            key: const ValueKey('income_title'),
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              key: const ValueKey('income_amount'),
              TextSpan(
                children: [
                  TextSpan(
                    text: formatAmount(figures.income),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const TextSpan(
                    text: ' FCFA',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              style: const TextStyle(color: AppColors.primary),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF2B2B2B),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _count,
              key: const ValueKey('income_count'),
              style: const TextStyle(color: Color(0xFFDDDDDD), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.boxKey,
    required this.label,
    required this.value,
    required this.color,
  });

  final String boxKey;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              key: ValueKey(boxKey),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Une ligne de « Mes dépenses » : pastille orange avec une icône, libellé, jour, montant rouge.
class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({
    required this.expense,
    required this.now,
    required this.onDelete,
  });

  final Expense expense;
  final DateTime now;
  final VoidCallback onDelete;

  /// Une icône selon le libellé (courses, transport…), une icône neutre sinon.
  static IconData _iconFor(String label) {
    final text = label.toLowerCase();
    bool has(List<String> words) => words.any(text.contains);
    if (has(['march', 'achat', 'course', 'stock'])) {
      return Icons.shopping_cart_outlined;
    }
    if (has(['transport', 'taxi', 'moto', 'zem', 'bus', 'essence'])) {
      return Icons.local_taxi_outlined;
    }
    if (has(['repas', 'manger', 'resto', 'nourriture'])) {
      return Icons.restaurant_outlined;
    }
    if (has(['loyer', 'électricité', 'electricite', 'eau', 'facture'])) {
      return Icons.receipt_long_outlined;
    }
    return Icons.payments_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: ValueKey('expense_${expense.id}'),
      onLongPress: onDelete,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primarySoft,
              ),
              child: Icon(
                _iconFor(expense.label),
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatDayLabel(expense.spentAt, now: now),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '−\u00A0${formatFcfaShort(expense.amount)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.debit,
                  ),
                ),
              ),
            ),
            IconButton(
              key: ValueKey('delete_${expense.id}'),
              tooltip: 'Supprimer',
              visualDensity: VisualDensity.compact,
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

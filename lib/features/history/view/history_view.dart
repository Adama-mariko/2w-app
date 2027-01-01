import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/widgets/transaction_tile.dart';
import '../repositories/history_repository.dart';
import '../view_model/history_view_model.dart';

/// Écrans 15 et 38 : l'historique complet, par jour, avec filtres et recherche.
/// Sert d'onglet « Historique » de la barre du bas.
class HistoryView extends StatefulWidget {
  const HistoryView({this.active = true, this.viewModel, super.key});

  /// Faux quand l'onglet n'est pas affiché : on relit la liste en redevenant actif.
  final bool active;

  final HistoryViewModel? viewModel;

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> with WidgetsBindingObserver {
  late final HistoryViewModel _viewModel;
  final TextEditingController _search = TextEditingController();
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ?? HistoryViewModel(history: sl<HistoryRepository>());
    WidgetsBinding.instance.addObserver(this);
    _viewModel.load();
  }

  @override
  void didUpdateWidget(covariant HistoryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _viewModel.load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.active) _viewModel.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _search.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (!_searching) {
      _search.clear();
      _viewModel.setQuery('');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<HistoryViewModel>(
        builder: (context, vm, _) => Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            centerTitle: true,
            title: _searching
                ? TextField(
                    key: const ValueKey('history_search'),
                    controller: _search,
                    autofocus: true,
                    onChanged: vm.setQuery,
                    decoration: const InputDecoration(
                      hintText: 'Nom, montant ou référence',
                      border: InputBorder.none,
                    ),
                  )
                : const Text('Historique'),
            actions: [
              IconButton(
                key: const ValueKey('search_toggle'),
                tooltip: _searching ? 'Fermer la recherche' : 'Rechercher',
                onPressed: _toggleSearch,
                icon: Icon(
                  _searching ? Icons.close_rounded : Icons.search_rounded,
                ),
              ),
            ],
          ),
          body: SafeArea(child: _Body(viewModel: vm)),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.viewModel});

  final HistoryViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    if (!viewModel.hasLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        _Filters(viewModel: viewModel),
        Expanded(
          child: RefreshIndicator(onRefresh: viewModel.load, child: _content()),
        ),
      ],
    );
  }

  Widget _content() {
    if (viewModel.hasFailed) {
      return _Message(
        icon: Icons.cloud_off_outlined,
        title: 'Historique indisponible',
        text:
            'Vérifiez votre connexion, puis tirez vers le bas pour réessayer.',
        messageKey: 'history_error',
      );
    }
    if (viewModel.isEmpty) {
      return _Message(
        icon: Icons.receipt_long_outlined,
        title: 'Aucune transaction pour l\'instant',
        text: 'Vos paiements et recharges apparaîtront ici.',
        messageKey: 'history_empty',
      );
    }
    if (viewModel.noResult) {
      return _Message(
        icon: Icons.search_off_rounded,
        title: 'Aucun résultat',
        text: viewModel.hasActiveSearch
            ? 'Aucune transaction ne correspond à votre recherche.'
            : 'Aucune transaction dans cette catégorie.',
        messageKey: 'history_no_result',
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        for (final group in viewModel.groups) ...[
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 2),
            child: Text(
              group.title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.textMuted,
              ),
            ),
          ),
          for (final item in group.items)
            TransactionTile(
              item: item,
              now: viewModel.now,
              timeOnly: true,
              onTap: () =>
                  Get.toNamed<void>(Routes.transactionDetail, arguments: item),
            ),
        ],
        if (viewModel.canLoadMore)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: OutlinedButton(
              key: const ValueKey('load_more'),
              onPressed: viewModel.isLoadingMore ? null : viewModel.loadMore,
              child: viewModel.isLoadingMore
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Voir les plus anciennes'),
            ),
          ),
      ],
    );
  }
}

/// Les filtres en pilule grise, l'onglet choisi en orange plein (maquette).
class _Filters extends StatelessWidget {
  const _Filters({required this.viewModel});

  final HistoryViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    const labels = {
      HistoryFilter.all: 'Tout',
      HistoryFilter.credits: 'Crédits',
      HistoryFilter.debits: 'Débits',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Container(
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
                  key: ValueKey('filter_${entry.key.name}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => viewModel.setFilter(entry.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: viewModel.filter == entry.key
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
                          color: viewModel.filter == entry.key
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
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.text,
    required this.messageKey,
  });

  final IconData icon;
  final String title;
  final String text;
  final String messageKey;

  @override
  Widget build(BuildContext context) {
    // Dans un ListView pour que « tirer pour rafraîchir » fonctionne aussi ici.
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 48),
        Icon(icon, size: 64, color: const Color(0xFF8CC8F0)),
        const SizedBox(height: 16),
        Text(
          title,
          key: ValueKey(messageKey),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(height: 1.4, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

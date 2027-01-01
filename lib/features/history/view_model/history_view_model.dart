import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/utils/date_format.dart';
import '../../home/models/transaction_item.dart';
import '../repositories/history_repository.dart';

enum HistoryFilter { all, credits, debits }

/// Un jour de l'historique : son titre (« AUJOURD'HUI ») et ses lignes.
class HistoryGroup {
  const HistoryGroup(this.title, this.items);

  final String title;
  final List<TransactionItem> items;
}

/// Écran 15 (et 38 quand il est vide) : toutes les opérations, par jour, filtrables et
/// cherchables. Le filtre et la recherche se font sur la liste déjà chargée.
class HistoryViewModel extends BaseViewModel {
  HistoryViewModel({required this.history, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final HistoryRepository history;
  final DateTime Function() _clock;

  List<TransactionItem> _all = const [];
  HistoryFilter _filter = HistoryFilter.all;
  String _query = '';
  bool _loaded = false;
  bool _failed = false;
  bool _loadingMore = false;
  int _limit = HistoryRepository.pageSize;
  bool _canLoadMore = false;

  DateTime get now => _clock();
  HistoryFilter get filter => _filter;
  String get query => _query;

  /// Vrai dès que la première lecture est finie (réussie ou non).
  bool get hasLoaded => _loaded;

  /// Aucune liste n'a pu être lue (ni réseau ni cache).
  bool get hasFailed => _failed && _all.isEmpty;

  bool get isLoadingMore => _loadingMore;

  /// Il y a peut-être des opérations plus anciennes.
  bool get canLoadMore => _canLoadMore;

  /// Le compte n'a aucune opération : écran 38.
  bool get isEmpty => _loaded && !hasFailed && _all.isEmpty;

  bool get hasActiveSearch => _query.trim().isNotEmpty;

  /// Les lignes visibles après filtre et recherche.
  List<TransactionItem> get visible {
    final needle = _query.trim().toLowerCase();
    return [
      for (final item in _all)
        if (_matchesFilter(item) && (needle.isEmpty || _matches(item, needle)))
          item,
    ];
  }

  /// Il y a des opérations, mais le filtre ou la recherche n'en garde aucune.
  bool get noResult => _all.isNotEmpty && visible.isEmpty;

  /// Les lignes visibles, regroupées par jour (ordre conservé).
  List<HistoryGroup> get groups {
    final result = <HistoryGroup>[];
    var current = <TransactionItem>[];
    DateTime? day;
    for (final item in visible) {
      if (day != null && !isSameDay(day, item.createdAt)) {
        result.add(HistoryGroup(formatDayHeader(day, now: now), current));
        current = <TransactionItem>[];
      }
      day = item.createdAt;
      current.add(item);
    }
    if (day != null) {
      result.add(HistoryGroup(formatDayHeader(day, now: now), current));
    }
    return result;
  }

  bool _matchesFilter(TransactionItem item) => switch (_filter) {
    HistoryFilter.all => true,
    HistoryFilter.credits => item.isCredit,
    HistoryFilter.debits => !item.isCredit,
  };

  bool _matches(TransactionItem item, String needle) {
    // « 12 000 » ou « 12000 » trouvent tous deux 12 000 F.
    final digits = needle.replaceAll(RegExp(r'\s+'), '');
    return item.title.toLowerCase().contains(needle) ||
        item.label.toLowerCase().contains(needle) ||
        item.reference.toLowerCase().contains(needle) ||
        item.amount.toString().contains(digits);
  }

  void setFilter(HistoryFilter value) {
    if (_filter == value) return;
    _filter = value;
    notifyListeners();
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  /// Relit la première page (tirer pour rafraîchir, retour dans l'app, onglet rouvert).
  Future<void> load() async {
    _limit = HistoryRepository.pageSize;
    await _fetch();
  }

  /// Charge les opérations plus anciennes.
  Future<void> loadMore() async {
    if (_loadingMore || !_canLoadMore) return;
    _loadingMore = true;
    notifyListeners();
    _limit += HistoryRepository.pageSize;
    await _fetch();
    _loadingMore = false;
    notifyListeners();
  }

  Future<void> _fetch() async {
    final result = await history.loadTransactions(limit: _limit);
    result.fold((_) => _failed = true, (items) {
      _failed = false;
      _all = items;
      _canLoadMore = items.length >= _limit;
    });
    _loaded = true;
    notifyListeners();
  }
}

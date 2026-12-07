import 'package:flutter/foundation.dart';
import 'package:skylight/data/repositories/planner_repository.dart';
import 'package:skylight/domain/models/live_events_catalog.dart';
import 'package:skylight/domain/models/planner_models.dart';
import 'package:skylight/domain/use_cases/savings_calculator.dart';

/// ViewModel for the cosmetic & Traveling Spirit savings planner tab.
class PlannerViewModel extends ChangeNotifier {
  PlannerViewModel({
    required this._repository,
    this._calculator = const SavingsCalculator(),
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  final PlannerRepository _repository;
  final SavingsCalculator _calculator;
  final DateTime Function() _clock;

  CurrencyWallet _wallet = const CurrencyWallet();
  List<WishlistItem> _items = const [];
  bool _isLoaded = false;

  CurrencyWallet get wallet => _wallet;
  List<WishlistItem> get items => List.unmodifiable(_items);
  bool get isLoaded => _isLoaded;

  AffordabilityForecast get forecast =>
      _calculator.evaluate(wallet: _wallet, items: _items, nowUtc: _clock());

  Future<void> load() async {
    _wallet = await _repository.loadWallet();
    _items = await _repository.loadWishlist(_clock());
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> updateWallet(CurrencyWallet updated) async {
    _wallet = updated;
    notifyListeners();
    await _repository.saveWallet(updated);
  }

  Future<void> addItem(WishlistItem item) async {
    _items = [..._items, item];
    notifyListeners();
    await _repository.saveWishlist(_items);
  }

  /// Imports selected nodes from a [TravelingSpiritPreset], skipping duplicates already saved.
  Future<int> importSpiritNodes({
    required TravelingSpiritPreset spirit,
    required Set<String> selectedNodeIds,
  }) async {
    final existingIds = _items.map((e) => e.id).toSet();
    final added = <WishlistItem>[];
    final now = _clock();
    final deadline =
        (spirit.visitEndUtc != null && spirit.visitEndUtc!.isAfter(now))
        ? spirit.visitEndUtc
        : null;

    for (final node in spirit.nodes) {
      if (!selectedNodeIds.contains(node.id)) continue;
      final candidate = node.toWishlistItem(
        spiritName: spirit.spiritName,
        deadlineUtc: deadline,
      );
      if (existingIds.add(candidate.id)) {
        added.add(candidate);
      }
    }

    if (added.isEmpty) return 0;

    _items = [..._items, ...added];
    notifyListeners();
    await _repository.saveWishlist(_items);
    return added.length;
  }

  Future<void> togglePurchased(String id) async {
    _items = _items
        .map((i) => i.id == id ? i.copyWith(isPurchased: !i.isPurchased) : i)
        .toList();
    notifyListeners();
    await _repository.saveWishlist(_items);
  }

  Future<void> removeItem(String id) async {
    _items = _items.where((i) => i.id != id).toList();
    notifyListeners();
    await _repository.saveWishlist(_items);
  }
}

import 'package:flutter/foundation.dart';
import 'package:skylight/data/repositories/planner_repository.dart';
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

  AffordabilityForecast get forecast => _calculator.evaluate(
        wallet: _wallet,
        items: _items,
        nowUtc: _clock(),
      );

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

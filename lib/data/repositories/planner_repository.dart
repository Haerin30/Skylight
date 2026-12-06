import 'package:skylight/data/services/storage_service.dart';
import 'package:skylight/domain/models/planner_models.dart';

/// Repository managing the player's currency wallet and cosmetic/TS wishlists.
class PlannerRepository {
  PlannerRepository({required StorageService storageService})
      : _storage = storageService;

  static const _walletKey = 'skylight_wallet_v1';
  static const _wishlistKey = 'skylight_wishlist_v1';

  final StorageService _storage;

  Future<CurrencyWallet> loadWallet() async {
    final json = await _storage.readJsonMap(_walletKey);
    if (json == null) {
      return const CurrencyWallet(
        candles: 65,
        hearts: 12,
        ascendedCandles: 8,
        seasonalCandles: 24,
        dailyCandleRate: 15,
      );
    }
    return CurrencyWallet.fromJson(json);
  }

  Future<void> saveWallet(CurrencyWallet wallet) async {
    await _storage.writeJsonMap(_walletKey, wallet.toJson());
  }

  Future<List<WishlistItem>> loadWishlist(DateTime nowUtc) async {
    final list = await _storage.readJsonList(_wishlistKey);
    if (list == null) {
      final starter = _starterWishlist(nowUtc);
      await saveWishlist(starter);
      return starter;
    }
    return list.map(WishlistItem.fromJson).toList();
  }

  Future<void> saveWishlist(List<WishlistItem> items) async {
    await _storage.writeJsonList(
      _wishlistKey,
      items.map((e) => e.toJson()).toList(),
    );
  }

  List<WishlistItem> _starterWishlist(DateTime nowUtc) {
    final nextWeek = nowUtc.toUtc().add(const Duration(days: 6));
    return [
      WishlistItem(
        id: 'starter_ts_cape',
        title: 'Traveling Spirit Cape',
        category: 'Traveling Spirit',
        candlesCost: 75,
        deadlineUtc: nextWeek,
      ),
      WishlistItem(
        id: 'starter_ts_buff',
        title: 'Traveling Spirit Wing Buff + Node',
        category: 'Traveling Spirit',
        candlesCost: 15,
        ascendedCost: 2,
        deadlineUtc: nextWeek,
      ),
      const WishlistItem(
        id: 'starter_ts_emote',
        title: 'Emote Upgrades (Lv. 2–4)',
        category: 'Traveling Spirit',
        heartsCost: 13,
      ),
    ];
  }
}

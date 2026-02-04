import 'dart:developer';
import '../../../core/network/legacy_backend_api.dart';
import '../data/marketing_place_dao.dart';
import '../data/marketing_place_model.dart';

class MarketingPlaceSyncService {
  final LegacyBackendApi api;
  final DaoMarketingPlace dao = DaoMarketingPlace();

  MarketingPlaceSyncService(this.api);

  Future<void> sync({
    required String device,
    required String companyToken,
  }) async {
    if (companyToken.isEmpty) {
      log('[PLACE SYNC] companyToken vide → skip');
      return;
    }

    final res = await api.places(
      companyToken: companyToken,
      deviceNumber: device,
    );

    final rawPlaces = res['place_marketing'];
    if (rawPlaces is! List) return;

    for (final p in rawPlaces) {
      if (p is! Map) continue;

      final token = p['place_token']?.toString();
      if (token == null || token.isEmpty) continue;

      final existing = await dao.getMarketingPlaceByToken(token);

      final place = MarketingPlace(
        id: existing?.id,
        name: (p['place_name']
            ?? p['libelle']
            ?? p['designation']
            ?? p['name_place']
            ?? '').toString(),

        placeToken: token,
      );

      if (existing == null) {
        await dao.insertMarketingPlace(place);
      } else {
        await dao.updateMarketingPlace(place);
      }
    }

    log('[PLACE SYNC] OK');
  }
}

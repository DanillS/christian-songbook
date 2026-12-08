/// Localized presentation of sync summaries and the small set of stable API
/// errors returned by the optional server.
library;

import '../../l10n/app_localizations.dart';
import '../api/api_client.dart';
import '../sync/sync_service.dart';

String localizeSyncSummary(AppLocalizations l10n, SyncSummary summary) {
  if (summary.total == 0) return l10n.syncNothing;
  final parts = <String>[
    if (summary.favoritesPushed > 0)
      l10n.syncFavoritesUp(summary.favoritesPushed),
    if (summary.collectionsPushed > 0)
      l10n.syncSetlistsUp(summary.collectionsPushed),
    if (summary.submissionsPushed > 0)
      l10n.syncSubmissionsUp(summary.submissionsPushed),
    if (summary.favoritesPulled > 0)
      l10n.syncFavoritesDown(summary.favoritesPulled),
    if (summary.collectionsPulled > 0)
      l10n.syncSetlistsDown(summary.collectionsPulled),
  ];
  return l10n.syncResult(parts.join(', '));
}

String localizeApiError(AppLocalizations l10n, Object error) {
  final text = '$error';
  if (text.contains('Укажите адрес сервера')) return l10n.serverUrlRequired;
  if (text.contains('Сначала укажите адрес сервера')) {
    return l10n.serverUrlFirst;
  }
  if (error is ApiException) {
    if (text.contains('Сервер не вернул токен')) return l10n.serverNoToken;
    if (text.contains('Требуется вход')) return l10n.authRequired;
  }
  return text;
}

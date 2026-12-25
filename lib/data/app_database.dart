import 'package:sembast/utils/database_utils.dart';

export 'app_database_errors.dart';
export 'app_database_io.dart'
    if (dart.library.js_interop) 'app_database_web.dart';

/// Elimina solo l'abbinamento locale e le copie temporanee degli scambi
/// con il lettore. Schede, versioni e sincronizzazione Drive restano intatte.
Future<void> removeObsoleteReaderData(Database database) async {
  const obsolete = {'picco_local', 'picco_last_v1', 'picco_receipts_v1'};
  final stores = getNonEmptyStoreNames(
    database,
  ).where(obsolete.contains).toList();
  if (stores.isEmpty) return;
  await database.transaction((txn) async {
    for (final name in stores) {
      await stringMapStoreFactory.store(name).delete(txn);
    }
  });
}

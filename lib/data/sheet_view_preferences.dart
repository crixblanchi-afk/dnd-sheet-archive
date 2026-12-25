import 'package:flutter/widgets.dart';
import 'package:sembast/sembast.dart';

/// Le modalità di visualizzazione della scheda, nell'ordine del menù.
enum SheetViewMode {
  pages('A pagine'),
  scroll('A scorrimento'),
  vertical('Verticale'),
  verticalPages('Verticale a pagine'),
  compact('Compatta');

  bool get isVertical =>
      this == vertical || this == verticalPages || this == compact;

  const SheetViewMode(this.label);

  final String label;
}

enum PageSpeed {
  instant('Istantanea', 0),
  fast('Rapida', 140),
  normal('Normale', 300),
  slow('Lenta', 550);

  const PageSpeed(this.label, this.ms);
  final String label;
  final int ms;
  void go(PageController controller, int page) {
    if (ms == 0) {
      controller.jumpToPage(page);
    } else {
      controller.animateToPage(
        page,
        duration: Duration(milliseconds: ms),
        curve: Curves.easeInOut,
      );
    }
  }
}

/// Preferenza locale: non fa parte delle schede o dei backup su Drive.
class SheetViewPreferences extends ChangeNotifier {
  SheetViewPreferences.inMemory({SheetViewMode mode = SheetViewMode.pages})
    : _database = null,
      _mode = mode;

  SheetViewPreferences._(this._database, this._mode);

  static final _store = StoreRef<String, String>('app_preferences');
  static const _recordKey = 'sheet_view_mode';

  final Database? _database;
  SheetViewMode _mode;
  Future<void> _writeTail = Future<void>.value();

  PageSpeed _speed = PageSpeed.instant;
  PageSpeed get speed => _speed;
  Future<void> setSpeed(PageSpeed speed) {
    _speed = speed;
    notifyListeners();
    return _save('page_speed', speed.name);
  }

  SheetViewMode get mode => _mode;

  static Future<SheetViewPreferences> open(Database database) async {
    final saved = await _store.record(_recordKey).get(database);
    final mode = saved == 'picco'
        ? SheetViewMode.compact
        : SheetViewMode.values.firstWhere(
            (mode) => mode.name == saved,
            orElse: () => SheetViewMode.pages,
          );
    final speed = await _store.record('page_speed').get(database);
    return SheetViewPreferences._(database, mode)
      .._speed = PageSpeed.values.firstWhere(
        (v) => v.name == speed,
        orElse: () => PageSpeed.instant,
      );
  }

  Future<void> setMode(SheetViewMode mode) {
    if (_mode != mode) {
      _mode = mode;
      notifyListeners();
    }
    return _save(_recordKey, mode.name);
  }

  Future<void> _save(String key, String value) {
    final database = _database;
    if (database == null) return Future<void>.value();
    // Scritture in ordine anche con cambi rapidi; un errore non blocca i
    // tentativi successivi e viene comunicato al selettore.
    _writeTail = _writeTail.then<void>(
      (_) async {
        await _store.record(key).put(database, value);
      },
      onError: (Object _, StackTrace _) async {
        await _store.record(key).put(database, value);
      },
    );
    return _writeTail;
  }
}

class SheetViewPreferenceScope extends InheritedNotifier<SheetViewPreferences> {
  const SheetViewPreferenceScope({
    super.key,
    required SheetViewPreferences preferences,
    required super.child,
  }) : super(notifier: preferences);

  static SheetViewPreferences? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<SheetViewPreferenceScope>()
      ?.notifier;
}

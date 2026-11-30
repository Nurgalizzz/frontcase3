import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'models.dart';

/// Настройки и общий доступ к API. В симуляторе iOS localhost — это ваш Mac.
class AppState extends ChangeNotifier {
  AppState(this._prefs) : _baseUrl = _prefs.getString(_key) ?? defaultUrl;

  static const _key = 'orchestratorBaseUrl';

  /// Адрес API по умолчанию. Для сборок, которые раздаём людям (APK, веб),
  /// задаётся при сборке: `--dart-define=API_BASE_URL=https://…`.
  /// Без флага — локальный стенд (`docker compose up`).
  static const defaultUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:8000');

  final SharedPreferences _prefs;
  String _baseUrl;

  /// Меняется, когда список заказов нужно перечитать (создан новый заказ).
  int ordersRevision = 0;

  String get baseUrl => _baseUrl;

  set baseUrl(String value) {
    _baseUrl = value.trim().isEmpty ? defaultUrl : value.trim();
    _prefs.setString(_key, _baseUrl);
    notifyListeners();
  }

  Uri get baseUri => Uri.tryParse(_baseUrl) ?? Uri.parse(defaultUrl);

  ApiClient get api => ApiClient(baseUri);

  /// Имитаторы поставщиков: тот же хост, порты 8101–8104 (docker-compose.yml).
  ApiClient simulator(Supplier s) => ApiClient(baseUri.replace(port: s.simulatorPort, path: ''));

  /// Админ-API имитаторов доступен только на локальном стенде: в облаке он
  /// намеренно закрыт (SIMULATOR_ADMIN_ENABLED=0, без авторизации).
  bool get simulatorsAvailable {
    final host = baseUri.host;
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '10.0.2.2' ||
        host.startsWith('192.168.') ||
        host.startsWith('10.') ||
        host.endsWith('.local');
  }

  void ordersChanged() {
    ordersRevision++;
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope).notifier!;
}

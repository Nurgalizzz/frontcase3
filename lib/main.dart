import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api/app_state.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/trips_screen.dart';
import 'theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  final prefs = await SharedPreferences.getInstance();
  runApp(TravelApp(state: AppState(prefs)));
}

class TravelApp extends StatelessWidget {
  const TravelApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
        state: state,
        child: MaterialApp(
          title: 'Поездки',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          locale: const Locale('ru'),
          home: const MainShell(),
        ),
      );
}

/// Нижнее меню: Главная · Поездки · Профиль.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  static void selectTab(BuildContext context, int index) =>
      context.findAncestorStateOfType<_MainShellState>()?.select(index);

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  void select(int i) => setState(() => index = i);

  @override
  Widget build(BuildContext context) => Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: index,
          children: const [HomeScreen(), TripsScreen(), ProfileScreen()],
        ),
        bottomNavigationBar: _FloatingNav(index: index, onSelect: select),
      );
}

/// Плавающее «стеклянное» меню: выбранный пункт — в светло-голубой плашке.
class _FloatingNav extends StatelessWidget {
  const _FloatingNav({required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Главная'),
    (Icons.work_outline_rounded, Icons.work_rounded, 'Поездки'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Профиль'),
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: Glass(
            blur: true,
            radius: 30,
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelect(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: i == index ? AppColors.navSelected : Colors.transparent,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(i == index ? _items[i].$2 : _items[i].$1,
                                size: 22, color: i == index ? AppColors.primary : AppColors.textSecondary),
                            const SizedBox(height: 2),
                            Text(
                              _items[i].$3,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: i == index ? FontWeight.w600 : FontWeight.w500, fontVariations: wght(i == index ? FontWeight.w600 : FontWeight.w500),
                                color: i == index ? AppColors.primary : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

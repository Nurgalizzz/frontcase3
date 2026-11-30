import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'debug_screen.dart';

/// «Профиль · Настройки приложения»: адрес бэкенда, проверка сервиса, отладка.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final controller = TextEditingController(text: AppScope.read(context).baseUrl);
  String? health;
  bool healthOk = false;
  bool checking = false;

  Future<void> _check() async {
    setState(() => checking = true);
    final api = AppScope.read(context).api;
    try {
      await api.health();
      final ready = await api.ready();
      setState(() {
        healthOk = true;
        health = 'Сервис готов, миграция ${ready['migration'] ?? '—'}';
      });
    } on ApiException catch (e) {
      setState(() {
        healthOk = false;
        health = e.toString();
      });
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  void _save() {
    AppScope.read(context).baseUrl = controller.text;
    controller.text = AppScope.read(context).baseUrl;
    FocusScope.of(context).unfocus();
    showSnack(context, 'Адрес сохранён');
    _check();
  }

  @override
  Widget build(BuildContext context) => AppBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
            children: [
              const AppLogo(),
              const SizedBox(height: 12),
              const ScreenTitle('Профиль', subtitle: 'Настройки приложения'),
              const SizedBox(height: 18),
              Glass(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      Icon(Icons.dns_outlined, color: AppColors.textSecondary),
                      SizedBox(width: 10),
                      SectionTitle('Сервер оркестратора'),
                    ]),
                    const SizedBox(height: 12),
                    TextField(
                      controller: controller,
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, fontVariations: wght600),
                      decoration: const InputDecoration(hintText: AppState.defaultUrl),
                      onSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: FilledButton(onPressed: _save, child: const Text('Сохранить'))),
                      const SizedBox(width: 10),
                      TextButton(
                        onPressed: () {
                          controller.text = AppState.defaultUrl;
                          _save();
                        },
                        child: const Text('По умолчанию'),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    const InfoNote('В симуляторе iOS localhost — это ваш Mac. Бэкенд запускается в папке бэкенда командой:'),
                    const SizedBox(height: 6),
                    const Padding(
                      padding: EdgeInsets.only(left: 27),
                      child: Text('docker compose up -d --build --wait',
                          style: TextStyle(fontFamily: 'Menlo', fontSize: 12, color: AppColors.textSecondary)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Glass(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Column(children: [
                  FieldRow(
                    icon: Icons.monitor_heart_outlined,
                    label: '/health и /ready',
                    value: 'Проверить сервис',
                    onTap: checking ? null : _check,
                    trailing: checking
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : null,
                  ),
                  if (health != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InfoNote(
                        health!,
                        color: healthOk ? AppColors.success : AppColors.danger,
                        icon: healthOk ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded,
                      ),
                    ),
                  const RowDivider(),
                  FieldRow(
                    icon: Icons.bug_report_outlined,
                    label: 'Демо-сценарии',
                    value: 'Сбои поставщиков',
                    onTap: () =>
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DebugScreen())),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text('Поездки, версия 1.0', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ),
            ],
          ),
        ),
      );
}

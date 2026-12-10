import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/app_config.dart';
import 'core/network/connectivity_provider.dart';
import 'core/network/dio_provider.dart';
import 'core/router/app_router.dart';
import 'core/storage/storage_provider.dart';
import 'core/theme/app_theme.dart';
import 'features/notices/data/debug_switch_impl.dart';
import 'features/notices/data/mock_http_adapter.dart';
import 'features/notices/data/mock_notice_store.dart';
import 'features/notices/data/notice_repository_impl.dart';
import 'features/notices/domain/debug_switch.dart';
import 'features/notices/domain/notice_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  final sharedPrefs = await SharedPreferences.getInstance();

  final dio = Dio(BaseOptions(baseUrl: AppConfig.baseUrl));
  final noticeStore = MockNoticeStore(
    readIds:
        sharedPrefs
            .getStringList(MockNoticeStore.readIdsPreferenceKey)
            ?.toSet() ??
        {},
  );
  dio.httpClientAdapter = MockHttpClientAdapter(store: noticeStore);
  final debugSwitch = DebugSwitchImpl();
  final connectivity = Connectivity();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('bn')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          debugSwitchProvider.overrideWithValue(debugSwitch),
          connectivityProvider.overrideWithValue(connectivity),
          dioProvider.overrideWithValue(dio),
          noticeRepositoryProvider.overrideWith(
            (ref) => NoticeRepositoryImpl(
              dio: dio,
              prefs: sharedPrefs,
              connectivity: connectivity,
              debugSwitch: debugSwitch,
              store: noticeStore,
            ),
          ),
        ],
        child: const MyApp(),
      ),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Notice 101',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}

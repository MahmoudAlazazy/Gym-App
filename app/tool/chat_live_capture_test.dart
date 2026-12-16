// The chat with his real coach in the header, from the live API.
//
//   flutter test --no-pub tool/chat_live_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/chat/data/datasources/api_chat_source.dart';
import 'package:gym_app/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:gym_app/features/chat/domain/usecases/chat_usecases.dart';
import 'package:gym_app/features/chat/presentation/chat_controller.dart';
import 'package:gym_app/features/chat/presentation/chat_host.dart';
import 'package:gym_app/features/home/data/datasources/api_home_data_source.dart';
import 'package:gym_app/features/home/data/repositories/home_repository_impl.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/Inter-400.ttf',
    'assets/fonts/Inter-500.ttf',
    'assets/fonts/Inter-600.ttf',
    'assets/fonts/Inter-700.ttf',
  ]);
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
  ]);
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('chat with the real coach in the header', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(
        tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/prod_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
    });
    final chat = ChatRepositoryImpl(ApiChatSource(api));
    final controller = ChatController(
      load: LoadConversation(chat),
      send: SendChatMessage(chat),
    );
    final loadOverview = LoadHomeOverview(
        HomeRepositoryImpl(ApiHomeDataSource(CachedApiClient(api))));

    tester.view.physicalSize = const Size(672, 1500);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final locale in const ['ar', 'en']) {
      await tester.runAsync(() async {
        await controller.load();
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: Locale(locale),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: ChatHost(controller: controller, loadOverview: loadOverview),
        ));
        await Future<void>.delayed(const Duration(seconds: 3));
      });
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-chat-header-$locale.png'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(seconds: 21));
  });
}

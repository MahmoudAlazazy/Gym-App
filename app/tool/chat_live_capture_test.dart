// What the "message" button on the home coach card opens: the ChatScreen the
// /chat route builds, reading the owner's own thread off the live API.
//
// The thread is fetched for real, then handed to the screen as the answer it
// would have got: a golden has no clock for a socket, so the render starts from
// the same list the phone shows once the read lands.
//
//   flutter test --no-pub tool/chat_live_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/chat/data/datasources/api_chat_source.dart';
import 'package:gym_app/features/chat/domain/entities/chat_attachment.dart';
import 'package:gym_app/features/chat/domain/entities/chat_message.dart';
import 'package:gym_app/features/chat/domain/repositories/chat_repository.dart';
import 'package:gym_app/features/chat/domain/usecases/chat_usecases.dart';
import 'package:gym_app/features/chat/presentation/chat_controller.dart';
import 'package:gym_app/features/chat/presentation/screens/chat_screen.dart';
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
  final iconFile =
      File('/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

/// The conversation the API answered with, standing in for the network once it
/// has already answered.
class _Answered implements ChatRepository {
  const _Answered(this.messages);

  final List<ChatMessage> messages;

  @override
  Future<List<ChatMessage>> conversation() async => messages;

  @override
  Stream<List<ChatMessage>> watch() => Stream<List<ChatMessage>>.value(messages);

  @override
  Future<void> send(String body, {String? clientToken}) async {}

  @override
  Future<void> sendAttachment(ChatAttachment attachment, {String? clientToken}) async {}

  @override
  Stream<bool> peerTyping() => const Stream<bool>.empty();

  @override
  Future<void> setTyping(bool typing) async {}
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the coach thread the message button opens', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
    late List<ChatMessage> thread;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/prod_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      thread = await ApiChatSource(api).conversation();
    });
    expect(thread, isNotEmpty, reason: 'the capture is of a thread that exists');

    tester.view.physicalSize = const Size(672, 1400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final locale in const ['ar', 'en']) {
      final repo = _Answered(thread);
      final controller = ChatController(
        load: LoadConversation(repo),
        send: SendChatMessage(repo),
        watch: WatchConversation(repo),
        sendAttachment: SendChatAttachment(repo),
        watchTyping: WatchPeerTyping(repo),
        setTyping: SetChatTyping(repo),
      );
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        // Exactly what the /chat route hands the screen: the controller and the
        // meal check-in, and no coach name, so the header reads as it does.
        home: ChatScreen(controller: controller, onCheckInMeal: () {}),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-chat-live-$locale.png'));
      controller.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });
}

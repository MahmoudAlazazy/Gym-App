// Capture for approval: a photo and a clip in the thread, with no frame of
// padding around either of them, and the words under the picture.
//
//   flutter test --no-pub tool/chat_media_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/chat/domain/entities/chat_attachment.dart';
import 'package:gym_app/features/chat/domain/entities/chat_message.dart';
import 'package:gym_app/features/chat/domain/repositories/chat_repository.dart';
import 'package:gym_app/features/chat/domain/usecases/chat_usecases.dart';
import 'package:gym_app/features/chat/presentation/chat_thread_cubit.dart';
import 'package:gym_app/features/chat/presentation/screens/chat_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'stills_overrides.dart';
import 'package:gym_app/core/error/app_failure.dart';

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

class _Thread implements ChatRepository {

  @override
  Future<Either<AppFailure, List<ChatMessage>>> olderThan(DateTime before,
          {int limit = 50}) async =>
      right(const <ChatMessage>[]);
  @override
  Future<Either<AppFailure, List<ChatMessage>>> conversation() async => Right([
        ChatMessage(
          id: 'm2',
          body: 'الصورة دي من الجيم الصبح',
          sentAt: DateTime(2026, 12, 16, 9, 20),
          fromMe: false,
          attachmentPath: 'chat-media/photo.png',
          attachmentType: 'image',
          attachmentName: 'photo.png',
          mediaUrl: 'https://fitclub-api-9nnt.onrender.com/api/v1/uploads/poster1',
        ),
        ChatMessage(
          id: 'm3',
          body: '',
          sentAt: DateTime(2026, 12, 16, 9, 24),
          fromMe: true,
          attachmentPath: 'chat-media/clip.mp4',
          attachmentType: 'video',
          attachmentName: 'clip.mp4',
          mediaUrl: 'https://fitclub-api-9nnt.onrender.com/api/v1/uploads/clip1',
          readAt: DateTime(2026, 12, 16, 9, 25),
        ),
        ChatMessage(
          id: 'm4',
          body: 'ده فيديو آخر مجموعة بنش',
          sentAt: DateTime(2026, 12, 16, 9, 30),
          fromMe: false,
          attachmentPath: 'chat-media/clip2.mp4',
          attachmentType: 'video',
          attachmentName: 'clip2.mp4',
          mediaUrl: 'https://fitclub-api-9nnt.onrender.com/api/v1/uploads/clip2',
        ),
      ]);

  @override
  Stream<List<ChatMessage>> watch() => const Stream.empty();

  @override
  Future<Either<AppFailure, Unit>> send(String body,
          {String? clientToken}) async =>
      Right(unit);

  @override
  Future<Either<AppFailure, Unit>> sendAttachment(ChatAttachment attachment,
          {String? clientToken, void Function(double)? onProgress}) async =>
      Right(unit);

  @override
  Future<Either<AppFailure, Unit>> deleteMessage(String messageId,
          {required bool forEveryone}) async =>
      Right(unit);

  @override
  Stream<bool> peerTyping() => const Stream.empty();

  @override
  Future<Either<AppFailure, Unit>> setTyping(bool typing) async => Right(unit);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('a photo and a clip sit in the bubble, nothing frames them',
      (tester) async {
    final thread = _Thread();
    final controller = ChatThreadCubit(
      load: LoadConversation(thread),
      send: SendChatMessage(thread),
      watch: WatchConversation(thread),
      sendAttachment: SendChatAttachment(thread),
    );
    await tester.runAsync(controller.load);

    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    HttpOverrides.global = StillsOverrides(StillsClient({
      'poster1': '/tmp/chat-photo.png',
    }));

    for (final locale in ['ar', 'en']) {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ChatScreen(cubit: controller, coachName: 'Ahmed Shawky'),
      ));
      await tester.pump();
      // The photo is fetched through the fake client, which only answers inside
      // a real async turn.
      await tester.runAsync(() => Future<void>.delayed(
          const Duration(milliseconds: 600)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/chat-media-$locale.png'));
    }
    HttpOverrides.global = null;
  });
}

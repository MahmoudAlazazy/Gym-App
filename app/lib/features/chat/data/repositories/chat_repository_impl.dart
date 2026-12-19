import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/chat_attachment.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_source.dart';

class ChatRepositoryImpl implements ChatRepository {
  const ChatRepositoryImpl(this._remote);

  final ChatSource _remote;

  @override
  Future<List<ChatMessage>> conversation() async {
    try {
      return await _remote.conversation();
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Stream<List<ChatMessage>> watch() => _remote.watch();

  @override
  Future<void> send(String body, {String? clientToken}) async {
    try {
      await _remote.send(body, clientToken: clientToken);
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<void> sendAttachment(ChatAttachment attachment,
      {String? clientToken,
      void Function(double progress)? onProgress}) async {
    try {
      await _remote.sendAttachment(attachment,
          clientToken: clientToken, onProgress: onProgress);
    } on StorageException catch (e) {
      throw AppException(e.message, code: e.statusCode ?? 'storage');
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<void> deleteMessage(String messageId, {required bool forEveryone}) async {
    try {
      await _remote.deleteMessage(messageId, forEveryone: forEveryone);
    } on StorageException catch (e) {
      throw AppException(e.message, code: e.statusCode ?? 'storage');
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Stream<bool> peerTyping() => _remote.peerTyping();

  @override
  Future<void> setTyping(bool typing) => _remote.setTyping(typing);
}

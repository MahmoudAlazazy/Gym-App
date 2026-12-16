import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/membership_plan.dart';
import '../../domain/repositories/membership_repository.dart';
import '../datasources/membership_remote_data_source.dart';

class MembershipRepositoryImpl implements MembershipRepository {
  const MembershipRepositoryImpl(this._remote);

  final MembershipRemoteDataSource _remote;

  @override
  Future<MembershipOffers> load() async {
    try {
      return await _remote.load();
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<void> submit(
      {required MembershipPlan plan, required String receiptPath}) async {
    try {
      await _remote.submit(plan: plan, receiptPath: receiptPath);
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<String> uploadReceipt(
      {required Uint8List bytes, required String extension}) async {
    try {
      return await _remote.uploadReceipt(bytes: bytes, extension: extension);
    } on StorageException catch (e) {
      throw AppException(e.message, code: e.statusCode ?? 'storage');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<void> cancel(String id) => _remote.cancel(id);
}

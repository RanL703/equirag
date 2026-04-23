import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audit_job.dart';
import '../services/api_service.dart';

class UserAuditsNotifier extends StateNotifier<AsyncValue<List<AuditJob>>> {
  UserAuditsNotifier(this._ref) : super(const AsyncValue.loading()) {
    load();
  }

  final Ref _ref;

  Future<void> load() async {
    try {
      final audits = await _ref.read(apiServiceProvider).listAudits();
      state = AsyncValue.data(audits);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  void upsert(AuditJob audit) {
    final current = state.valueOrNull ?? const <AuditJob>[];
    final next = <AuditJob>[
      audit,
      ...current.where((existing) => existing.id != audit.id),
    ]..sort((left, right) => right.updatedAt.compareTo(left.updatedAt));
    state = AsyncValue.data(next);
  }

  void remove(String auditId) {
    final current = state.valueOrNull ?? const <AuditJob>[];
    state = AsyncValue.data(
      current.where((audit) => audit.id != auditId).toList(),
    );
  }
}

final userAuditsProvider =
    StateNotifierProvider<UserAuditsNotifier, AsyncValue<List<AuditJob>>>(
      (ref) => UserAuditsNotifier(ref),
    );

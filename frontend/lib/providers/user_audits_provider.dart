import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audit_job.dart';

class UserAuditsNotifier extends StateNotifier<List<AuditJob>> {
  UserAuditsNotifier()
      : super(
          <AuditJob>[
            AuditJob(
              id: 'historic-demo',
              userId: 'demo-user',
              createdAt: DateTime.now().subtract(const Duration(days: 6)),
              updatedAt: DateTime.now().subtract(const Duration(days: 6)),
              name: 'Loan fairness baseline',
              sourceType: SourceType.csv,
              protectedAttributes: const <String>['gender', 'region'],
              counterfactualCount: 500,
              status: AuditStatus.complete,
            ),
          ],
        );

  void upsert(AuditJob audit) {
    final others = state.where((existing) => existing.id != audit.id).toList();
    state = <AuditJob>[audit, ...others]
      ..sort((left, right) => right.updatedAt.compareTo(left.updatedAt));
  }
}

final userAuditsProvider =
    StateNotifierProvider<UserAuditsNotifier, List<AuditJob>>(
  (ref) => UserAuditsNotifier(),
);

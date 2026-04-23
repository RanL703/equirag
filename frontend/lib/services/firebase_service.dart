import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/schema_config_provider.dart';

class FirebaseService {
  Future<String> uploadCsv(SchemaConfigState state) async {
    final sanitizedName =
        state.fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return 'uploads/demo-user/$sanitizedName';
  }
}

final firebaseServiceProvider = Provider<FirebaseService>(
  (ref) => FirebaseService(),
);

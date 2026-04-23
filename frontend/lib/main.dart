import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/new_audit/audit_config_screen.dart';
import 'screens/new_audit/audit_progress_screen.dart';
import 'screens/new_audit/schema_config_screen.dart';
import 'screens/new_audit/source_selection_screen.dart';
import 'screens/remediation_simulator_screen.dart';
import 'screens/report_dashboard_screen.dart';
import 'utils/constants.dart';
import 'utils/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: EquiRagApp()));
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: kRouteAuth,
    routes: <RouteBase>[
      GoRoute(
        path: kRouteAuth,
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: kRouteHome,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: kRouteSourceSelection,
        builder: (context, state) => const SourceSelectionScreen(),
      ),
      GoRoute(
        path: kRouteSchemaConfig,
        builder: (context, state) => const SchemaConfigScreen(),
      ),
      GoRoute(
        path: kRouteAuditConfig,
        builder: (context, state) => const AuditConfigScreen(),
      ),
      GoRoute(
        path: kRouteAuditProgress,
        builder: (context, state) => const AuditProgressScreen(),
      ),
      GoRoute(
        path: '/report/:auditId',
        builder: (context, state) => ReportDashboardScreen(
          auditId: state.pathParameters['auditId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/report/:auditId/remediate',
        builder: (context, state) => RemediationSimulatorScreen(
          auditId: state.pathParameters['auditId'] ?? '',
        ),
      ),
    ],
  );
});

class EquiRagApp extends ConsumerWidget {
  const EquiRagApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'EquiRAG',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
    );
  }
}

import 'package:flutter/foundation.dart';

const String kApiBaseUrl = kDebugMode
    ? 'http://localhost:8080'
    : 'https://equirag-backend-xxxx-el.a.run.app';

const String kRouteAuth = '/';
const String kRouteHome = '/home';
const String kRouteSourceSelection = '/new-audit/source';
const String kRouteSchemaConfig = '/new-audit/schema';
const String kRouteAuditConfig = '/new-audit/config';
const String kRouteAuditProgress = '/new-audit/progress';

const List<int> kCounterfactualOptions = <int>[100, 500, 1000, 5000];
const int kMinimumIntersectionalCellSize = 30;
const double kDirViolationThreshold = 0.8;
const double kDifferenceViolationThreshold = 0.1;

const Map<String, String> kSeverityLabels = <String, String>{
  'none': 'PASS',
  'low': 'LOW',
  'medium': 'MEDIUM',
  'high': 'HIGH',
  'critical': 'CRITICAL',
};

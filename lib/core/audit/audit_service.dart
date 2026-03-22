import 'package:gbe_app/core/di/injection.dart';
import 'package:gbe_app/core/database/app_database.dart';

/// Service for logging audit events
class AuditService {
  Future<void> log({
    required int userId,
    required String action,
    required String entityType,
    String? entityId,
    String? details,
  }) async {
    final db = getIt<AppDatabase>();
    await db.into(db.auditLog).insert(
          AuditLogCompanion.insert(
            userId: userId,
            action: action,
            entityType: entityType,
            entityId: entityId != null ? Value(entityId) : const Value.absent(),
            details: details != null ? Value(details) : const Value.absent(),
            createdAt: DateTime.now(),
          ),
        );
  }
}

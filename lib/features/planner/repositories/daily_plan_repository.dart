import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/core/models/ai_models.dart';

/// Persists AI-generated daily plans.
/// Each plan is stored per-user per-day: users/{userId}/daily_plans/{date}
class DailyPlanRepository {
  final FirebaseFirestore _firestore;

  DailyPlanRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _plansCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('daily_plans');

  String _docId(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.toIso8601String().split('T').first;
  }

  /// Save (or overwrite) the plan for a given day.
  Future<void> savePlan(String userId, DateTime date, AiPlanningResult plan) async {
    final data = plan.toFirestore()
      ..['date'] = Timestamp.fromDate(DateTime(date.year, date.month, date.day))
      ..['created_at'] = FieldValue.serverTimestamp();
    await _plansCollection(userId).doc(_docId(date)).set(data, SetOptions(merge: true));
  }

  /// Load today's plan if one exists.
  Future<AiPlanningResult?> getPlanForDate(String userId, DateTime date) async {
    final doc = await _plansCollection(userId).doc(_docId(date)).get();
    if (!doc.exists) return null;
    return AiPlanningResult.fromFirestore(doc.data()!);
  }
}

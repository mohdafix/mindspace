import 'package:cloud_firestore/cloud_firestore.dart';

/// Generic Firestore helper for user-scoped collections.
/// All paths are: users/{userId}/{collection}/{documentId}
class FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Get user-scoped collection reference.
  CollectionReference<Map<String, dynamic>> userCollection(
    String userId,
    String collection,
  ) => _firestore.collection('users').doc(userId).collection(collection);

  /// Get a single document.
  Future<DocumentSnapshot<Map<String, dynamic>>> getDocument(
    String userId,
    String collection,
    String documentId,
  ) => userCollection(userId, collection).doc(documentId).get();

  /// Add a document with auto-generated ID.
  Future<DocumentReference<Map<String, dynamic>>> addDocument(
    String userId,
    String collection,
    Map<String, dynamic> data,
  ) => userCollection(userId, collection).add(data);

  /// Set a document with specific ID.
  Future<void> setDocument(
    String userId,
    String collection,
    String documentId,
    Map<String, dynamic> data, {
    bool merge = false,
  }) => userCollection(userId, collection).doc(documentId).set(data, SetOptions(merge: merge));

  /// Update a document.
  Future<void> updateDocument(
    String userId,
    String collection,
    String documentId,
    Map<String, dynamic> data,
  ) => userCollection(userId, collection).doc(documentId).update(data);

  /// Delete a document.
  Future<void> deleteDocument(
    String userId,
    String collection,
    String documentId,
  ) => userCollection(userId, collection).doc(documentId).delete();

  /// Query documents with optional filters.
  /// Supports pagination with lastDocument.
  Future<QuerySnapshot<Map<String, dynamic>>> queryDocuments(
    String userId,
    String collection, {
    List<QueryFilter>? filters,
    String? orderBy,
    bool descending = false,
    int? limit,
    DocumentSnapshot? startAfter,
  }) {
    Query<Map<String, dynamic>> query = userCollection(userId, collection);
    if (filters != null) {
      for (final filter in filters) {
        query = query.where(filter.field, isEqualTo: filter.isEqualTo, isGreaterThan: filter.isGreaterThan, isLessThan: filter.isLessThan, arrayContains: filter.arrayContains);
      }
    }
    if (orderBy != null) query = query.orderBy(orderBy, descending: descending);
    if (startAfter != null) query = query.startAfterDocument(startAfter);
    if (limit != null) query = query.limit(limit);
    return query.get();
  }
}

class QueryFilter {
  final String field;
  final dynamic isEqualTo;
  final dynamic isGreaterThan;
  final dynamic isLessThan;
  final dynamic arrayContains;

  const QueryFilter({
    required this.field,
    this.isEqualTo,
    this.isGreaterThan,
    this.isLessThan,
    this.arrayContains,
  });
}

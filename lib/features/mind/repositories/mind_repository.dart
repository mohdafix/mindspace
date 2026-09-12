import 'package:cloud_firestore/cloud_firestore.dart';

class MindRepository {
  final FirebaseFirestore _firestore;

  MindRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _memoriesCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('memories');
      
  CollectionReference<Map<String, dynamic>> _projectsCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('projects');
      
  CollectionReference<Map<String, dynamic>> _contactsCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('contacts');

  // Memories CRUD placeholder
  Future<List<Map<String, dynamic>>> getMemories(String userId, {int limit = 50}) async {
    final snapshot = await _memoriesCollection(userId).limit(limit).get();
    return snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList();
  }

  Future<String> createMemory(String userId, Map<String, dynamic> memoryData) async {
    final docRef = await _memoriesCollection(userId).add(memoryData);
    return docRef.id;
  }

  Future<void> updateMemory(String userId, String memoryId, Map<String, dynamic> data) async {
    await _memoriesCollection(userId).doc(memoryId).update(data);
  }

  Future<void> deleteMemory(String userId, String memoryId) async {
    await _memoriesCollection(userId).doc(memoryId).delete();
  }

  // Projects CRUD placeholder
  Future<List<Map<String, dynamic>>> getProjects(String userId, {int limit = 50}) async {
    final snapshot = await _projectsCollection(userId).limit(limit).get();
    return snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList();
  }

  // Contacts CRUD placeholder
  Future<List<Map<String, dynamic>>> getContacts(String userId, {int limit = 50}) async {
    final snapshot = await _contactsCollection(userId).limit(limit).get();
    return snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList();
  }
}

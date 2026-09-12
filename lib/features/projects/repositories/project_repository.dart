import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/core/models/project_model.dart';

class ProjectRepository {
  final FirebaseFirestore _firestore;

  ProjectRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _projectsCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('projects');

  Future<List<Project>> getProjects(String userId) async {
    final snapshot = await _projectsCollection(userId).get();
    return snapshot.docs.map((doc) => Project.fromDocument(doc)).toList();
  }

  Future<Project?> getProject(String userId, String projectId) async {
    final doc = await _projectsCollection(userId).doc(projectId).get();
    if (!doc.exists) return null;
    return Project.fromDocument(doc);
  }

  /// Looks up an existing project by name (case-insensitive).
  Future<Project?> findByName(String userId, String name) async {
    final snapshot = await _projectsCollection(userId)
        .where('name', isEqualTo: name.trim())
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    return Project.fromDocument(snapshot.docs.first);
  }

  /// Returns the existing project with [name], or creates one if it doesn't exist.
  Future<Project?> getOrCreateProject(String userId, String name,
      {int colorValue = 0xFF9D4EDD}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;

    final existing = await findByName(userId, trimmed);
    if (existing != null) return existing;

    final docRef = await _projectsCollection(userId).add(Project(
          id: '',
          name: trimmed,
          colorValue: colorValue,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ).toFirestore());
    final snapshot = await docRef.get();
    return Project.fromDocument(snapshot);
  }

  Future<void> deleteProject(String userId, String projectId) async {
    await _projectsCollection(userId).doc(projectId).delete();
  }
}
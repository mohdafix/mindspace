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
    final search = name.trim().toLowerCase();
    if (search.isEmpty) return null;
    
    final snapshot = await _projectsCollection(userId).get();
    for (final doc in snapshot.docs) {
      final p = Project.fromDocument(doc);
      if (p.name.toLowerCase() == search) {
        return p;
      }
    }
    return null;
  }

  /// Returns the existing project with [name], or creates one if it doesn't exist.
  Future<Project?> getOrCreateProject(String userId, String name,
      {int colorValue = 0xFF9D4EDD}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;

    final existing = await findByName(userId, trimmed);
    if (existing != null) return existing;
    return createProject(userId, trimmed, colorValue: colorValue);
  }

  Future<Project> createProject(String userId, String name, 
      {String? description,
      String? client,
      ProjectStatus status = ProjectStatus.active,
      int colorValue = 0xFF9D4EDD,
      double? contractValue,
      DateTime? startDate,
      DateTime? endDate,
      bool aiBuilt = false,
      String? sourceDocumentUrl}) async {
    final docRef = await _projectsCollection(userId).add(Project(
          id: '',
          name: name,
          description: description,
          client: client,
          status: status,
          colorValue: colorValue,
          contractValue: contractValue,
          startDate: startDate,
          endDate: endDate,
          aiBuilt: aiBuilt,
          sourceDocumentUrl: sourceDocumentUrl,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ).toFirestore());
    final snapshot = await docRef.get();
    return Project.fromDocument(snapshot);
  }

  Future<void> deleteProject(String userId, String projectId) async {
    await _projectsCollection(userId).doc(projectId).delete();
  }

  /// Updates only the progress value of a project (used after tracker recalculation).
  Future<void> updateProjectProgress(String userId, String projectId, double progress) async {
    await _projectsCollection(userId).doc(projectId).update({
      'progress_value': progress,
      'updated_at': Timestamp.fromDate(DateTime.now()),
    });
  }

  /// Updates an existing project document with all fields.
  Future<void> updateProject(String userId, Project project) async {
    await _projectsCollection(userId).doc(project.id).update(
      project.toFirestore()..[  'updated_at'] = Timestamp.fromDate(DateTime.now()),
    );
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/core/services/firestore_service.dart';
import 'package:mindspace/features/lists/models/list_model.dart';
import 'package:uuid/uuid.dart';

class ListRepository {
  final FirestoreService _firestore;
  final String _collection = 'lists';
  final _uuid = const Uuid();

  ListRepository({FirestoreService? firestore}) 
      : _firestore = firestore ?? FirestoreService();

  Stream<List<ListModel>> watchLists(String userId) {
    return _firestore.userCollection(userId, _collection)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ListModel.fromMap(doc.data(), doc.id))
            .toList());
  }
  
  Stream<ListModel?> watchList(String userId, String listId) {
    return _firestore.userCollection(userId, _collection)
        .doc(listId)
        .snapshots()
        .map((snapshot) {
          if (!snapshot.exists || snapshot.data() == null) return null;
          return ListModel.fromMap(snapshot.data()!, snapshot.id);
        });
  }

  Future<List<ListModel>> getLists(String userId, {int limit = 10}) async {
    final snapshot = await _firestore.userCollection(userId, _collection)
        .orderBy('updatedAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => ListModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<ListModel?> getList(String userId, String listId) async {
    final doc = await _firestore.getDocument(userId, _collection, listId);
    if (!doc.exists || doc.data() == null) return null;
    return ListModel.fromMap(doc.data()!, doc.id);
  }

  Future<ListModel> createList(String userId, String title, {String? type, List<String> items = const []}) async {
    final now = DateTime.now();
    final listId = _uuid.v4();
    
    final listItems = items.asMap().entries.map((entry) => ListItemModel(
      id: _uuid.v4(),
      text: entry.value,
      isCompleted: false,
      order: entry.key,
    )).toList();

    final newList = ListModel(
      id: listId,
      userId: userId,
      title: title,
      type: type,
      items: listItems,
      createdAt: now,
      updatedAt: now,
    );

    await _firestore.setDocument(userId, _collection, listId, newList.toMap());
    return newList;
  }

  Future<void> updateList(String userId, ListModel list) async {
    final updatedList = list.copyWith(updatedAt: DateTime.now());
    await _firestore.updateDocument(userId, _collection, list.id, updatedList.toMap());
  }

  Future<void> deleteList(String userId, String listId) async {
    await _firestore.deleteDocument(userId, _collection, listId);
  }

  // Helper methods for list items
  Future<void> toggleItem(String userId, String listId, String itemId, bool isCompleted) async {
    final list = await getList(userId, listId);
    if (list == null) throw Exception('List not found');

    final newItems = list.items.map((item) {
      if (item.id == itemId) {
        return item.copyWith(isCompleted: isCompleted);
      }
      return item;
    }).toList();

    await updateList(userId, list.copyWith(items: newItems));
  }

  Future<void> addListItem(String userId, String listId, String text) async {
    final list = await getList(userId, listId);
    if (list == null) throw Exception('List not found');

    final newItem = ListItemModel(
      id: _uuid.v4(),
      text: text,
      isCompleted: false,
      order: list.items.length,
    );

    final newItems = [...list.items, newItem];
    await updateList(userId, list.copyWith(items: newItems));
  }
  
  Future<void> editListItem(String userId, String listId, String itemId, String newText) async {
    final list = await getList(userId, listId);
    if (list == null) throw Exception('List not found');

    final newItems = list.items.map((item) {
      if (item.id == itemId) {
        return item.copyWith(text: newText);
      }
      return item;
    }).toList();

    await updateList(userId, list.copyWith(items: newItems));
  }

  Future<void> removeListItem(String userId, String listId, String itemId) async {
    final list = await getList(userId, listId);
    if (list == null) throw Exception('List not found');

    final newItems = list.items.where((item) => item.id != itemId).toList();
    
    // Reorder
    for (var i = 0; i < newItems.length; i++) {
      newItems[i] = newItems[i].copyWith(order: i);
    }

    await updateList(userId, list.copyWith(items: newItems));
  }
}

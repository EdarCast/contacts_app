import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final CollectionReference contactsCollection =
      FirebaseFirestore.instance.collection('contacts');

 
  Stream<QuerySnapshot> streamContacts() {
    return contactsCollection.orderBy('createdAt', descending: true).snapshots();
  }

  
  Future<void> addContact({
    required String name,
    required String phone,
    required String email,
    bool favorite = false,
  }) {
    return contactsCollection.add({
      'name': name,
      'phone': phone,
      'email': email,
      'favorite': favorite,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

 
  Future<void> updateContact({
    required String id,
    required String name,
    required String phone,
    required String email,
    required bool favorite,
  }) {
    return contactsCollection.doc(id).update({
      'name': name,
      'phone': phone,
      'email': email,
      'favorite': favorite,
    });
  }

  // Eliminar contacto
  Future<void> deleteContact(String id) {
    return contactsCollection.doc(id).delete();
  }

  // Cambiar favorito
  Future<void> toggleFavorite(String id, bool newValue) {
    return contactsCollection.doc(id).update({'favorite': newValue});
  }
}

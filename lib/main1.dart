import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_config1.dart';
import 'firestone_service1.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseConfig);
  runApp(const ContactsApp());
}

class ContactsApp extends StatelessWidget {
  const ContactsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'contacts_app',
      theme: ThemeData(
        primarySwatch: Colors.green,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const ContactsHomePage(),
    );
  }
}

class ContactsHomePage extends StatefulWidget {
  const ContactsHomePage({super.key});

  @override
  State<ContactsHomePage> createState() => _ContactsHomePageState();
}

class _ContactsHomePageState extends State<ContactsHomePage> {
  final FirestoreService _service = FirestoreService();


  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  bool _favorite = false;
  String? _editingId;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _openContactForm({DocumentSnapshot? doc}) {
    if (doc != null) {
     
      _editingId = doc.id;
      _nameCtrl.text = (doc.get('name') ?? '') as String;
      _phoneCtrl.text = (doc.get('phone') ?? '') as String;
      _emailCtrl.text = (doc.get('email') ?? '') as String;
      _favorite = (doc.get('favorite') ?? false) as bool;
    } else {
      
      _editingId = null;
      _nameCtrl.clear();
      _phoneCtrl.clear();
      _emailCtrl.clear();
      _favorite = false;
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(doc == null ? 'Agregar contacto' : 'Editar contacto'),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingrese nombre' : null,
                ),
                TextFormField(
                  controller: _phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Teléfono'),
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingrese teléfono' : null,
                ),
                TextFormField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(labelText: 'Correo electrónico'),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Ingrese correo';
                    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v)) return 'Correo inválido';
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Favorito'),
                    Checkbox(
                      value: _favorite,
                      onChanged: (val) => setState(() {
                        _favorite = val ?? false;
                      }),
                    )
                  ],
                )
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              if (_formKey.currentState?.validate() ?? false) {
                final name = _nameCtrl.text.trim();
                final phone = _phoneCtrl.text.trim();
                final email = _emailCtrl.text.trim();
                if (_editingId == null) {
                  
                  await _service.addContact(
                    name: name,
                    phone: phone,
                    email: email,
                    favorite: _favorite,
                  );
                } else {
                  
                  await _service.updateContact(
                    id: _editingId!,
                    name: name,
                    phone: phone,
                    email: email,
                    favorite: _favorite,
                  );
                }
                if (mounted) {
                  Navigator.of(context).pop();
                }
              }
            },
            child: Text(doc == null ? 'Guardar' : 'Actualizar'),
          )
        ],
      ),
    ).then((_) {
      
      setState(() {
        _favorite = false;
      });
    });
  }

  
  void _showContactDetails(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final String name = data['name'] ?? '';
    final String phone = data['phone'] ?? '';
    final String email = data['email'] ?? '';
    final bool favorite = data['favorite'] ?? false;
    final Timestamp? createdAtTs = data['createdAt'] as Timestamp?;
    final DateTime? createdAt = createdAtTs?.toDate();

    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              subtitle: Text('Tel: $phone\nCorreo: $email'),
              trailing: Icon(favorite ? Icons.star : Icons.star_border, color: favorite ? Colors.amber : null),
            ),
            if (createdAt != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text('Registrado: ${_formatDateTime(createdAt)}'),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _openContactForm(doc: doc);
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Editar'),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    final confirmed = await _confirmDelete();
                    if (confirmed) {
                      await _service.deleteContact(doc.id);
                    }
                  },
                  icon: const Icon(Icons.delete),
                  label: const Text('Eliminar'),
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmDelete() async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirmar'),
        content: const Text('¿Eliminar este contacto? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Eliminar')),
        ],
      ),
    );
    return res ?? false;
  }

  String _formatDateTime(DateTime dt) {
    
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yyyy $hh:$min';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('contacts_app'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _service.streamContacts(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error al obtener contactos'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No hay contactos.'),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _openContactForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar contacto'),
                  )
                ],
              ),
            );
          }

          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final String name = data['name'] ?? '';
              final bool favorite = data['favorite'] ?? false;
              final Timestamp? createdAtTs = data['createdAt'] as Timestamp?;
              final DateTime? createdAt = createdAtTs?.toDate();

              return ListTile(
                title: Text(name),
                subtitle: createdAt != null ? Text(_formatDateTime(createdAt)) : null,
                leading: CircleAvatar(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?')),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(favorite ? Icons.star : Icons.star_border),
                      color: favorite ? Colors.amber : null,
                      onPressed: () {
                        _service.toggleFavorite(doc.id, !favorite);
                      },
                      tooltip: favorite ? 'Quitar favorito' : 'Marcar favorito',
                    ),
                    PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == 'edit') {
                          _openContactForm(doc: doc);
                        } else if (value == 'delete') {
                          final confirmed = await _confirmDelete();
                          if (confirmed) await _service.deleteContact(doc.id);
                        } else if (value == 'view') {
                          _showContactDetails(doc);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(value: 'view', child: Text('Ver')),
                        const PopupMenuItem(value: 'edit', child: Text('Editar')),
                        const PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                      ],
                    ),
                  ],
                ),
                onTap: () => _showContactDetails(doc),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openContactForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

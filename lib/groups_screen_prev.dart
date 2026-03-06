import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'subjects_screen.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  final _groupNameController = TextEditingController();
  final _joinCodeController = TextEditingController();
  final _user = FirebaseAuth.instance.currentUser;

  // Генерируем случайный код из 6 символов
  String _generateGroupCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    return String.fromCharCodes(Iterable.generate(
        6, (_) => chars.codeUnitAt(Random().nextInt(chars.length))));
  }

  // Создание новой группы
  Future<void> _createGroup() async {
    if (_groupNameController.text.trim().isEmpty) return;

    final code = _generateGroupCode();
    await FirebaseFirestore.instance.collection('groups').doc(code).set({
      'name': _groupNameController.text.trim(),
      'adminId': _user!.uid,
      'code': code,
      'members': [_user.uid], // Создатель сразу в списке участников
      'createdAt': Timestamp.now(),
    });

    _groupNameController.clear();
    if (mounted) Navigator.pop(context);
  }

  // Вступление в существующую группу по коду
  Future<void> _joinGroup() async {
    final code = _joinCodeController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    final groupDoc = await FirebaseFirestore.instance.collection('groups').doc(code).get();

    if (groupDoc.exists) {
      await FirebaseFirestore.instance.collection('groups').doc(code).update({
        'members': FieldValue.arrayUnion([_user!.uid]),
      });
      _joinCodeController.clear();
      if (mounted) Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Группа с таким кодом не найдена'), backgroundColor: Colors.redAccent),
      );
    }
  }

  // Логика удаления или выхода
  Future<void> _deleteOrLeaveGroup(String groupId, String adminId, String groupName) async {
    final bool isAdmin = adminId == _user!.uid;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isAdmin ? 'Удалить группу?' : 'Выйти из группы?'),
        content: Text(isAdmin 
          ? 'Вы админ. Группа "$groupName" будет удалена для всех участников.' 
          : 'Вы больше не сможете просматривать конспекты группы "$groupName".'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade50),
            onPressed: () async {
              if (isAdmin) {
                await FirebaseFirestore.instance.collection('groups').doc(groupId).delete();
              } else {
                await FirebaseFirestore.instance.collection('groups').doc(groupId).update({
                  'members': FieldValue.arrayRemove([_user.uid]),
                });
              }
              if (mounted) Navigator.pop(context);
            },
            child: Text(isAdmin ? 'Удалить' : 'Выйти', style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Мои учебные группы')),
      body: StreamBuilder<QuerySnapshot>(
        // Слушаем изменения в реальном времени: только те группы, где мы в списке members
        stream: FirebaseFirestore.instance
            .collection('groups')
            .where('members', arrayContains: _user!.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('У вас пока нет групп.\nСоздайте новую или вступите по коду.', textAlign: TextAlign.center));
          }

          final groups = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index].data() as Map<String, dynamic>;
              final bool isAdmin = group['adminId'] == _user.uid;

              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  
                  leading: CircleAvatar(
                    backgroundColor: isAdmin ? Colors.amber.shade100 : Colors.blue.shade100,
                    child: Icon(isAdmin ? Icons.star : Icons.person, color: isAdmin ? Colors.orange : Colors.blue),
                  ),
                  title: Text(group['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Код доступа: ${group['code']}'),
                  trailing: IconButton(
                    icon: Icon(isAdmin ? Icons.delete_forever : Icons.exit_to_app, color: Colors.grey),
                    onPressed: () => _deleteOrLeaveGroup(group['code'], group['adminId'], group['name']),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute( 
                        builder: (context) => SubjectsScreen(
                          groupId: group['code'],
                          groupName: group['name'],
                          adminId: group['adminId'],
                        )
                      )
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      // Две кнопки: одна для создания, другая для вступления
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            heroTag: 'join_btn',
            onPressed: () => _showDialog(isCreate: false),
            tooltip: 'Вступить по коду',
            child: const Icon(Icons.group_add),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'create_btn',
            onPressed: () => _showDialog(isCreate: true),
            tooltip: 'Создать новую группу',
            child: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }

  void _showDialog({required bool isCreate}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isCreate ? 'Новая группа' : 'Вступить в группу'),
        content: TextField(
          controller: isCreate ? _groupNameController : _joinCodeController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: isCreate ? 'Название (например, ИТС-24)' : 'Введите 6-значный код',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
          ElevatedButton(
            onPressed: isCreate ? _createGroup : _joinGroup,
            child: Text(isCreate ? 'Создать' : 'Войти'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _groupNameController.dispose();
    _joinCodeController.dispose();
    super.dispose();
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'subjects_screen.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  // Функция для создания новой группы в облаке
  void _addGroup(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Создать группу'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Например: ИТС-21'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                // СОХРАНЕНИЕ В FIREBASE
                await FirebaseFirestore.instance.collection('groups').add({
                  'name': controller.text,
                  'createdAt': Timestamp.now(),
                });
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Создать'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Мои группы')),
      body: StreamBuilder<QuerySnapshot>(
        // СЛУШАЕМ ОБЛАКО В РЕАЛЬНОМ ВРЕМЕНИ
        stream: FirebaseFirestore.instance
            .collection('groups')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Ошибка доступа'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final groups = snapshot.data!.docs;

          if (groups.isEmpty) {
            return const Center(child: Text('У вас пока нет групп. Создайте первую!'));
          }

          return ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.group)),
                  title: Text(group['name']),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SubjectsScreen(
                          groupId: group.id, // Передаем ID из Firebase
                          groupName: group['name'], adminId: '',
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addGroup(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
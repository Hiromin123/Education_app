import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluter_app_l/notes_screen.dart';
import 'package:flutter/material.dart';

class SubjectsScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final String adminId;

  const SubjectsScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.adminId,
  });

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  final _subjectController = TextEditingController();
  final _user = FirebaseAuth.instance.currentUser;

  // Функция добавления предмета (только для админа)
  Future<void> _addSubject() async {
    if (_subjectController.text.trim().isEmpty) return;

    await FirebaseFirestore.instance
        .collection('groups')
        .doc(widget.groupId)
        .collection('subjects') // Подколлекция внутри группы
        .add({
      'name': _subjectController.text.trim(),
      'createdAt': Timestamp.now(),
    });

    _subjectController.clear();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    // Проверка: является ли текущий пользователь админом этой группы
    final bool isAdmin = _user?.uid == widget.adminId;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.groupName),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('groups')
            .doc(widget.groupId)
            .collection('subjects')
            .orderBy('name')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final subjects = snapshot.data!.docs;

          if (subjects.isEmpty) {
            return const Center(child: Text('В этой группе пока нет предметов.'));
          }

          return ListView.builder(
            itemCount: subjects.length,
            itemBuilder: (context, index) {
              final subject = subjects[index];
              return ListTile(
                leading: const Icon(Icons.folder, color: Colors.amber),
                title: Text(subject['name']),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => NotesScreen(
                      groupId: widget.groupId,
                      subjectId: subject.id,
                      subjectName: subject['name'],
      ),
    ),
  );
                  // Здесь будет переход к конспектам внутри предмета
                },
              );
            },
          );
        },
      ),
      // Кнопка добавления видна ТОЛЬКО админу
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              onPressed: _showAddSubjectDialog,
              child: const Icon(Icons.create_new_folder),
            )
          : null, // Если не админ — кнопки просто нет на экране
    );
  }

  void _showAddSubjectDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Добавить предмет'),
        content: TextField(
          controller: _subjectController,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Название (напр. Матанализ)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
          ElevatedButton(onPressed: _addSubject, child: const Text('Добавить')),
        ],
      ),
    );
  }
}
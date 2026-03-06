import 'package:dio/dio.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class NotesScreen extends StatefulWidget {
  final String groupId;
  final String subjectId;
  final String subjectName;

  const NotesScreen({
    super.key,
    required this.groupId,
    required this.subjectId,
    required this.subjectName,
  });

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  bool _isUploading = false;
  double _uploadProgress = 0; 

  // ДАННЫЕ БОТА 
  final String botToken = "8354907526:AAGzYilmeQHRl6NJvB_razGPu3GAXbs_iD8";
  final String chatId = "-1003576196705"; 

  // Функция для удаления файла (только запись из базы)
  Future<void> _deleteNote(String docId) async {
    try {
      await FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId)
          .collection('subjects')
          .doc(widget.subjectId)
          .collection('notes')
          .doc(docId)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Файл удален'), backgroundColor: Colors.orange),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка удаления: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // Диалог подтверждения удаления
  void _showDeleteDialog(String docId, String fileName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удаление'),
        content: Text('Вы уверены, что хотите удалить "$fileName"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              _deleteNote(docId);
              Navigator.pop(context);
            },
            child: const Text('Удалить', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadNote() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png', 'docx', 'zip'],
      withData: true,
    );

    if (result == null) return;

    setState(() {
      _isUploading = true;
      _uploadProgress = 0;
    });

    try {
      final fileBytes = result.files.single.bytes;
      final fileName = result.files.single.name;

      FormData formData = FormData.fromMap({
        "chat_id": chatId,
        "document": MultipartFile.fromBytes(fileBytes!, filename: fileName),
      });

      final response = await Dio().post(
        "https://api.telegram.org/bot$botToken/sendDocument",
        data: formData,
        onSendProgress: (sent, total) {
          setState(() {
            _uploadProgress = sent / total;
          });
        },
      );

      if (response.statusCode == 200) {
        final String fileId = response.data['result']['document']['file_id'];
        
        await FirebaseFirestore.instance
            .collection('groups').doc(widget.groupId)
            .collection('subjects').doc(widget.subjectId)
            .collection('notes')
            .add({
          'name': fileName,
          'telegram_file_id': fileId,
          'uploadedAt': Timestamp.now(),
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Конспект успешно добавлен!'), backgroundColor: Colors.green),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка загрузки: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _downloadNote(String fileId) async {
    try {
      final response = await Dio().get(
        "https://api.telegram.org/bot$botToken/getFile?file_id=$fileId",
      );
      final String filePath = response.data['result']['file_path'];
      final String downloadUrl = "https://api.telegram.org/file/bot$botToken/$filePath";
      final Uri url = Uri.parse(downloadUrl);
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw 'Не удалось открыть ссылку';
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ошибка при получении файла')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.subjectName)),
      body: _isUploading
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: _uploadProgress,
                          strokeWidth: 6,
                          backgroundColor: Colors.grey.shade200,
                        ),
                        Text("${(_uploadProgress * 100).toInt()}%"),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text('Отправляем файл в Telegram...'),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: _uploadProgress, borderRadius: BorderRadius.circular(10)),
                  ],
                ),
              ),
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('groups')
                  .doc(widget.groupId)
                  .collection('subjects')
                  .doc(widget.subjectId)
                  .collection('notes')
                  .orderBy('uploadedAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                final notes = snapshot.data!.docs;
                if (notes.isEmpty) return const Center(child: Text('Конспектов пока нет'));

                return ListView.builder(
                  itemCount: notes.length,
                  itemBuilder: (context, index) {
                    final doc = notes[index]; // Получаем документ целиком для доступа к ID
                    final note = doc.data() as Map<String, dynamic>;
                    
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.file_present, color: Colors.blue),
                        title: Text(note['name']),
                        subtitle: const Text('Нажмите, чтобы скачать'),
                        // Кнопка удаления для администратора
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          onPressed: () => _showDeleteDialog(doc.id, note['name']),
                        ),
                        onTap: () => _downloadNote(note['telegram_file_id']),
                      ),
                    );
                  },
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _uploadNote,
        label: const Text('Добавить конспект'),
        icon: const Icon(Icons.upload_file),
      ),
    );
  }
}
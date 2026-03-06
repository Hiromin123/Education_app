// ignore_for_file: unused_element

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // Импорт ядра Firebase
// Игнорируй ошибку ниже, пока не запустишь 'flutterfire configure'
import 'firebase_options.dart'; 
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_screen.dart';
import 'profile_screen.dart';
import 'groups_screen_prev.dart';
void main() async {
  // Гарантируем инициализацию связей Flutter перед запуском Firebase
  WidgetsFlutterBinding.ensureInitialized();
  
  // Инициализируем Firebase с настройками для текущей платформы
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
Widget build(BuildContext context) {
  return MaterialApp(
    title: 'Конспекты ИТС',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00B89C)),
      useMaterial3: true,
    ),
    
    home: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Если Snapshot имеет данные, значит пользователь залогинен
        if (snapshot.hasData) {
          return const MyHomePage(title: 'ИТС');
        }
        // Если данных нет — показываем экран входа/регистрации
        return const AuthScreen();
      },
    ),
  );
}
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  // ignore: unused_field
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      _counter++;
    });
  }

  @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      // Делаем шапку приятного цвета
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      title: Text(widget.title), // Заголовок "ИТС Кнопка"
      
      // Добавляем кнопки в правую часть AppBar
      actions: [
        IconButton(
          icon: const Icon(Icons.account_circle),
          tooltip: 'Мой профиль',
          onPressed: () {
            // Переход на экран профиля
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            );
          },
        ),
      ],
    ),
    body: Center(
      child: Column(
  mainAxisAlignment: MainAxisAlignment.center,
  children: <Widget>[
    // Иконка или логотип для красоты
    const Icon(
      Icons.school,
      size: 80,
      color: Color.fromARGB(255, 0, 184, 156),
    ),
    const SizedBox(height: 20),
    const Text(
      'База конспектов ИТС',
      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    ),
    const SizedBox(height: 10),
    const Text(
      'Здесь вы можете делиться учебными материалами',
      textAlign: TextAlign.center,
    ),
    const SizedBox(height: 40),
    
    // Кнопка перехода к списку групп
    SizedBox(
      width: 250,
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const GroupsScreen()),
          );
        },
        icon: const Icon(Icons.groups),
        label: const Text('Мои учебные группы'),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    ),
    
    const SizedBox(height: 16),
    
    // Вторая кнопка (например, для инструкций или быстрого поиска)
    SizedBox(
      width: 250,
      child: OutlinedButton.icon(
        onPressed: () {
          // Здесь можно добавить логику "Как это работает"
        },
        icon: const Icon(Icons.help_outline),
        label: const Text('Инструкция'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    ),
  ],
)
    ),
  );
}
}
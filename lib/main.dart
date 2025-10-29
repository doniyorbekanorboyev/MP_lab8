import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PersistenceApp());
}

/* ====================== MODEL ====================== */
class Note {
  int? id;
  String title;
  String content;
  Note({this.id, required this.title, required this.content});

  Map<String, dynamic> toMap() {
    var map = <String, dynamic>{'title': title, 'content': content};
    if (id != null) map['id'] = id;
    return map;
  }

  factory Note.fromMap(Map<String, dynamic> map) =>
      Note(id: map['id'], title: map['title'], content: map['content']);
}

/* ====================== DATABASE ====================== */
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _db;
  DatabaseHelper._init();

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB('notes.db');
    return _db!;
  }

  Future<Database> _initDB(String fileName) async {
    final dir = await getApplicationDocumentsDirectory();
    final path = join(dir.path, fileName);
    return openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE notes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        content TEXT
      )
    ''');
  }

  Future<int> insert(Note note) async {
    final db = await database;
    return await db.insert('notes', note.toMap());
  }

  Future<List<Note>> getAll() async {
    final db = await database;
    final maps = await db.query('notes', orderBy: 'id DESC');
    return maps.map((m) => Note.fromMap(m)).toList();
  }

  Future<int> update(Note note) async {
    final db = await database;
    return await db.update('notes', note.toMap(),
        where: 'id = ?', whereArgs: [note.id]);
  }

  Future<int> delete(int id) async {
    final db = await database;
    return await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }
}

/* ====================== FILE STORAGE ====================== */
class FileStorage {
  Future<String> get _localPath async {
    final dir = await getApplicationDocumentsDirectory();
    return dir.path;
  }

  Future<File> get _localFile async {
    final path = await _localPath;
    return File('$path/user_data.txt');
  }

  Future<String> readFile() async {
    try {
      final file = await _localFile;
      if (!(await file.exists())) return '';
      return await file.readAsString();
    } catch (e) {
      return 'Error: $e';
    }
  }

  Future<void> writeFile(String text) async {
    final file = await _localFile;
    await file.writeAsString(text);
  }
}

/* ====================== MAIN APP ====================== */
class PersistenceApp extends StatefulWidget {
  const PersistenceApp({super.key});

  @override
  State<PersistenceApp> createState() => _PersistenceAppState();
}

class _PersistenceAppState extends State<PersistenceApp> {
  bool _isDark = false;
  double _fontSize = 16;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDark = prefs.getBool('darkMode') ?? false;
      _fontSize = prefs.getDouble('fontSize') ?? 16;
    });
  }

  Future<void> _toggleDark(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', val);
    setState(() => _isDark = val);
  }

  Future<void> _changeFont(double val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('fontSize', val);
    setState(() => _fontSize = val);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Persisting Data',
      debugShowCheckedModeBanner: false,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      darkTheme: ThemeData.dark(useMaterial3: true),
      routes: {
        '/': (context) => HomeScreen(
              isDark: _isDark,
              fontSize: _fontSize,
              onThemeChanged: _toggleDark,
              onFontSizeChanged: _changeFont,
            ),
        '/notes': (context) => const NotesScreen(),
        '/file': (context) => const FileScreen(),
      },
    );
  }
}

/* ====================== HOME SCREEN (Part A) ====================== */
class HomeScreen extends StatefulWidget {
  final bool isDark;
  final double fontSize;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<double> onFontSizeChanged;

  const HomeScreen({
    super.key,
    required this.isDark,
    required this.fontSize,
    required this.onThemeChanged,
    required this.onFontSizeChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _nameCtrl = TextEditingController();
  String _savedName = '';
  int _counter = 0;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _savedName = prefs.getString('name') ?? '';
      _counter = prefs.getInt('count') ?? 0;
    });
  }

  Future<void> _saveName() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name', _nameCtrl.text.trim());
    _nameCtrl.clear();
    _loadPrefs();
  }

  Future<void> _increment() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _counter++);
    await prefs.setInt('count', _counter);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.teal.shade50,
      appBar: AppBar(
        title: const Text('Part A — SharedPreferences'),
        backgroundColor: Colors.teal.shade400,
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: ListView(
          children: [
            Text('Task A1 — Save Username',
                style: TextStyle(
                    fontSize: widget.fontSize + 2,
                    color: Colors.teal.shade900,
                    fontWeight: FontWeight.bold)),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                  labelText: 'Enter your name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 6),
            ElevatedButton.icon(
                onPressed: _saveName,
                icon: const Icon(Icons.save),
                label: const Text('Save Name')),
            Text('Saved: $_savedName', style: TextStyle(fontSize: widget.fontSize)),
            const Divider(),
            Text('Task A2 — Counter',
                style: TextStyle(
                    fontSize: widget.fontSize + 2,
                    color: Colors.teal.shade900,
                    fontWeight: FontWeight.bold)),
            Row(
              children: [
                ElevatedButton(
                    onPressed: _increment, child: const Text('Increment')),
                const SizedBox(width: 12),
                Text('Count: $_counter',
                    style: TextStyle(fontSize: widget.fontSize)),
              ],
            ),
            const Divider(),
            Text('Task A3 — Theme & Font',
                style: TextStyle(
                    fontSize: widget.fontSize + 2,
                    color: Colors.teal.shade900,
                    fontWeight: FontWeight.bold)),
            SwitchListTile(
                title: const Text('Dark mode'),
                value: widget.isDark,
                onChanged: widget.onThemeChanged),
            Row(children: [
              const Text('Font size'),
              Expanded(
                child: Slider(
                  min: 12,
                  max: 24,
                  value: widget.fontSize,
                  onChanged: widget.onFontSizeChanged,
                ),
              ),
            ]),
            const Divider(),
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/notes'),
              icon: const Icon(Icons.note),
              label: const Text('Go to Notes (SQLite CRUD)'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/file'),
              icon: const Icon(Icons.insert_drive_file),
              label: const Text('Go to File Storage'),
            ),
          ],
        ),
      ),
    );
  }
}

/* ====================== NOTES SCREEN (Parts B & C) ====================== */
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final db = DatabaseHelper.instance;
  late Future<List<Note>> _notes;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
  _notes = db.getAll();
  setState(() {});
  }

  Future<void> _openForm([Note? note]) async {
    final titleCtrl = TextEditingController(text: note?.title ?? '');
    final contentCtrl = TextEditingController(text: note?.content ?? '');
    final isNew = note == null;

    await showDialog(
      context: context as BuildContext,
      builder: (context) => AlertDialog(
        title: Text(isNew ? 'Add Note' : 'Edit Note'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
          TextField(controller: contentCtrl, decoration: const InputDecoration(labelText: 'Content')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () async {
                if (isNew) {
                  await db.insert(Note(title: titleCtrl.text, content: contentCtrl.text));
                } else {
                  await db.update(Note(
                      id: note.id,
                      title: titleCtrl.text,
                      content: contentCtrl.text));
                }
                // ignore: use_build_context_synchronously
                Navigator.pop(context);
                _refresh();
              },
              child: const Text('Save')),
        ],
      ),
    );
  }

  Future<void> _delete(Note note) async {
    await db.delete(note.id!);
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue.shade50,
      appBar: AppBar(title: const Text('Notes — SQLite CRUD'), backgroundColor: Colors.blue.shade400),
      body: FutureBuilder<List<Note>>(
        future: _notes,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final data = snapshot.data!;
          if (data.isEmpty) return const Center(child: Text('No notes yet'));
          return ListView.builder(
            itemCount: data.length,
            itemBuilder: (context, i) {
              final n = data[i];
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  title: Text(n.title),
                  subtitle: Text(n.content),
                  trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _delete(n)),
                  onTap: () => _openForm(n),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue.shade400,
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

/* ====================== FILE STORAGE (Part D) ====================== */
class FileScreen extends StatefulWidget {
  const FileScreen({super.key});

  @override
  State<FileScreen> createState() => _FileScreenState();
}

class _FileScreenState extends State<FileScreen> {
  final _ctrl = TextEditingController();
  final _fs = FileStorage();
  String _content = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final text = await _fs.readFile();
    setState(() => _content = text);
  }

  Future<void> _save() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    await _fs.writeFile(text);
    _ctrl.clear();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.pink.shade50,
      appBar: AppBar(title: const Text('Part D — File Storage'), backgroundColor: Colors.pink.shade300),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          TextField(
            controller: _ctrl,
            decoration: const InputDecoration(
                labelText: 'Enter text to save', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 8),
          Row(children: [
            ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Write')),
            const SizedBox(width: 10),
            ElevatedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Read')),
          ]),
          const SizedBox(height: 12),
          Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              color: Colors.white,
              child: Text(_content.isEmpty ? '(empty file)' : _content)),
        ]),
      ),
    );
  }
}

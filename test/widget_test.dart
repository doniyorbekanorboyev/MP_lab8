import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PersistenceApp());
}

/* ---------- MODEL ---------- */
class Note {
  int? id;
  String title;
  String content;
  Note({this.id, required this.title, required this.content});
  factory Note.fromMap(Map<String, dynamic> m) =>
      Note(id: m['id'] as int?, title: m['title'], content: m['content']);
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{'title': title, 'content': content};
    if (id != null) map['id'] = id;
    return map;
  }
}

/* ---------- DATABASE ---------- */
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _db;
  DatabaseHelper._init();

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _initDB('notes.db');
    return _db!;
  }

  Future<Database> _initDB(String fileName) async {
    final dir = await getApplicationDocumentsDirectory();
    final path = join(dir.path, fileName);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertNote(Note note) async {
    final database = await db;
    return await database.insert('notes', note.toMap());
  }

  Future<List<Note>> getNotes() async {
    final database = await db;
    final result = await database.query('notes', orderBy: 'id DESC');
    return result.map((m) => Note.fromMap(m)).toList();
  }

  Future<int> updateNote(Note note) async {
    final database = await db;
    return await database.update('notes', note.toMap(),
        where: 'id = ?', whereArgs: [note.id]);
  }

  Future<int> deleteNote(int id) async {
    final database = await db;
    return await database.delete('notes', where: 'id = ?', whereArgs: [id]);
  }
}

/* ---------- FILE STORAGE ---------- */
class FileStorage {
  static const _fileName = 'user_data.txt';

  Future<File> _localFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(join(dir.path, _fileName));
  }

  Future<String> read() async {
    try {
      final f = await _localFile();
      if (!await f.exists()) return '';
      return await f.readAsString();
    } catch (e) {
      return 'Error: $e';
    }
  }

  Future<void> write(String text) async {
    final f = await _localFile();
    await f.writeAsString(text);
  }
}

/* ---------- MAIN APP ---------- */
class PersistenceApp extends StatefulWidget {
  const PersistenceApp({super.key});
  @override
  State<PersistenceApp> createState() => _PersistenceAppState();
}

class _PersistenceAppState extends State<PersistenceApp> {
  bool _isDark = false;
  double _fontSize = 16.0;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _isDark = p.getBool('isDark') ?? false;
      _fontSize = p.getDouble('fontSize') ?? 16.0;
    });
  }

  Future<void> _toggleTheme(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('isDark', v);
    setState(() => _isDark = v);
  }

  Future<void> _setFontSize(double size) async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble('fontSize', size);
    setState(() => _fontSize = size);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Persisting Data Lab',
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      routes: {
        '/': (context) => HomeScreen(
              isDark: _isDark,
              fontSize: _fontSize,
              onThemeChanged: _toggleTheme,
              onFontSizeChanged: _setFontSize,
            ),
        '/notes': (context) => const NotesListScreen(),
        '/noteDetail': (context) => const NoteDetailScreen(),
        '/file': (context) => const FileStorageScreen(),
      },
    );
  }
}

/* ---------- HOME SCREEN (PART A) ---------- */
class HomeScreen extends StatefulWidget {
  final bool isDark;
  final double fontSize;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<double> onFontSizeChanged;
  const HomeScreen(
      {super.key,
      required this.isDark,
      required this.fontSize,
      required this.onThemeChanged,
      required this.onFontSizeChanged});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _usernameController = TextEditingController();
  String _savedUsername = '';
  int _counter = 0;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _savedUsername = p.getString('username') ?? '';
      _counter = p.getInt('counter') ?? 0;
    });
  }

  Future<void> _saveUsername() async {
    final p = await SharedPreferences.getInstance();
    final text = _usernameController.text.trim();
    await p.setString('username', text);
    setState(() {
      _savedUsername = text;
      _usernameController.clear();
    });
  }

  Future<void> _incCounter() async {
    final p = await SharedPreferences.getInstance();
    setState(() => _counter++);
    await p.setInt('counter', _counter);
  }

  @override
  Widget build(BuildContext context) {
    final fs = widget.fontSize;
    return Scaffold(
      appBar: AppBar(title: const Text('Part A — SharedPreferences')),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: ListView(children: [
          Text('Task A1 — Save username', style: TextStyle(fontSize: fs + 2)),
          TextField(
              controller: _usernameController,
              decoration: const InputDecoration(
                  border: OutlineInputBorder(), labelText: 'Username')),
          ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Save'),
              onPressed: _saveUsername),
          Text('Saved username: $_savedUsername', style: TextStyle(fontSize: fs)),
          const Divider(),
          Text('Task A2 — Counter persistence', style: TextStyle(fontSize: fs + 2)),
          Row(children: [
            ElevatedButton(onPressed: _incCounter, child: const Text('Increment')),
            const SizedBox(width: 16),
            Text('Value: $_counter', style: TextStyle(fontSize: fs)),
          ]),
          const Divider(),
          Text('Task A3 — Dark mode & font size', style: TextStyle(fontSize: fs + 2)),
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
                  divisions: 6,
                  value: widget.fontSize,
                  onChanged: widget.onFontSizeChanged),
            ),
            Text(widget.fontSize.toStringAsFixed(0)),
          ]),
          const Divider(),
          ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/notes'),
              child: const Text('Go to Notes (Parts B & C — SQLite CRUD)')),
          ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/file'),
              child: const Text('Go to File Storage (Part D)')),
        ]),
      ),
    );
  }
}

/* ---------- NOTES LIST (PART B & C) ---------- */
class NotesListScreen extends StatefulWidget {
  const NotesListScreen({super.key});
  @override
  State<NotesListScreen> createState() => _NotesListScreenState();
}

class _NotesListScreenState extends State<NotesListScreen> {
  late Future<List<Note>> _future;
  final db = DatabaseHelper.instance;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() => setState(() => _future = db.getNotes());

  Future<void> _addDummy() async {
    await db.insertNote(Note(title: 'Dummy', content: 'This is a dummy note.'));
    _refresh();
  }

  Future<void> _confirmDelete(Note n) async {
    final ok = await showDialog<bool>(
      context: context as BuildContext,
      builder: (context) => AlertDialog(
        title: const Text('Delete?'),
        content: Text('Delete "${n.title}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await db.deleteNote(n.id!);
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Notes (SQLite)'),
          actions: [IconButton(onPressed: _addDummy, icon: const Icon(Icons.note_add))]),
      body: FutureBuilder<List<Note>>(
        future: _future,
        builder: (context, s) {
          if (s.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final notes = s.data ?? [];
          if (notes.isEmpty) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('No notes yet'),
                ElevatedButton(onPressed: _addDummy, child: const Text('Add Note')),
              ]),
            );
          }
          return ListView.builder(
            itemCount: notes.length,
            itemBuilder: (context, i) {
              final n = notes[i];
              return ListTile(
                title: Text(n.title),
                subtitle: Text(n.content,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () async {
                  await Navigator.pushNamed(context, '/noteDetail', arguments: n);
                  _refresh();
                },
                trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _confirmDelete(n)),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.pushNamed(context, '/noteDetail',
              arguments: Note(title: '', content: ''));
          _refresh();
        },
        child: const Icon(Icons.create),
      ),
    );
  }
}

/* ---------- NOTE DETAIL ---------- */
class NoteDetailScreen extends StatefulWidget {
  const NoteDetailScreen({super.key});
  @override
  State<NoteDetailScreen> createState() => _NoteDetailScreenState();
}

class _NoteDetailScreenState extends State<NoteDetailScreen> {
  final _titleCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  Note? _note;
  bool _isNew = true;
  final db = DatabaseHelper.instance;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context as BuildContext)!.settings.arguments;
    if (arg is Note) {
      _note = arg;
      _isNew = _note!.id == null;
      _titleCtrl.text = _note!.title;
      _contentCtrl.text = _note!.content;
    }
  }

  Future<void> _save() async {
    final t = _titleCtrl.text.trim();
    final c = _contentCtrl.text.trim();
    if (t.isEmpty && c.isEmpty) return;
    if (_isNew) {
      await db.insertNote(Note(title: t.isEmpty ? 'Untitled' : t, content: c));
    } else {
      await db.updateNote(Note(id: _note!.id, title: t, content: c));
    }
    Navigator.pop(context as BuildContext);
  }

  Future<void> _delete() async {
    if (_note?.id == null) return Navigator.pop(context as BuildContext);
    final ok = await showDialog<bool>(
      context: context as BuildContext,
      builder: (context) => AlertDialog(
        title: const Text('Delete?'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await db.deleteNote(_note!.id!);
      Navigator.pop(context as BuildContext);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'New Note' : 'Edit Note'),
        actions: [
          IconButton(icon: const Icon(Icons.delete), onPressed: _delete),
          IconButton(icon: const Icon(Icons.save), onPressed: _save),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Title')),
          const SizedBox(height: 8),
          Expanded(
              child: TextField(
                  controller: _contentCtrl,
                  decoration: const InputDecoration(labelText: 'Content'),
                  maxLines: null,
                  expands: true)),
        ]),
      ),
    );
  }
}

/* ---------- FILE STORAGE (PART D) ---------- */
class FileStorageScreen extends StatefulWidget {
  const FileStorageScreen({super.key});
  @override
  State<FileStorageScreen> createState() => _FileStorageScreenState();
}

class _FileStorageScreenState extends State<FileStorageScreen> {
  final _ctrl = TextEditingController();
  final _fs = FileStorage();
  String _content = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await _fs.read();
    setState(() => _content = s);
  }

  Future<void> _save() async {
    await _fs.write(_ctrl.text);
    _ctrl.clear();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Part D — File Storage')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          TextField(
              controller: _ctrl,
              decoration:
                  const InputDecoration(labelText: 'Text to write to user_data.txt')),
          Row(children: [
            ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Write')),
            const SizedBox(width: 8),
            ElevatedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Read')),
          ]),
          const SizedBox(height: 12),
          const Text('File content:'),
          Expanded(child: SingleChildScrollView(child: Text(_content))),
        ]),
      ),
    );
  }
}

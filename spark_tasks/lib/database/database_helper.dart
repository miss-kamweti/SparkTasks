import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'spark_tasks.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        due_date TEXT,
        category TEXT NOT NULL,
        category_color TEXT NOT NULL,
        category_icon TEXT NOT NULL,
        completed INTEGER DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
  }

  // Insert a new task
  Future<int> insertTask(Map<String, dynamic> task) async {
    final db = await database;
    return await db.insert('tasks', {
      'title': task['title'],
      'description': task['description'],
      'due_date': task['dueDate'],
      'category': task['category'],
      'category_color': _colorToString(task['categoryColor']),
      'category_icon': _iconToString(task['categoryIcon']),
      'completed': task['completed'] ? 1 : 0,
    });
  }

  // Get all tasks
  Future<List<Map<String, dynamic>>> getTasks() async {
    final db = await database;
    return await db.query('tasks', orderBy: 'id DESC');
  }

  // Update a task
  Future<int> updateTask(int id, Map<String, dynamic> task) async {
    final db = await database;
    return await db.update(
      'tasks',
      {
        'title': task['title'],
        'description': task['description'],
        'due_date': task['dueDate'],
        'category': task['category'],
        'category_color': _colorToString(task['categoryColor']),
        'category_icon': _iconToString(task['categoryIcon']),
        'completed': task['completed'] ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Delete a task
  Future<int> deleteTask(int id) async {
    final db = await database;
    return await db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Toggle task completion
  Future<int> toggleTaskCompletion(int id, bool completed) async {
    final db = await database;
    return await db.update(
      'tasks',
      {'completed': completed ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Helper methods to store colors and icons as strings
  String _colorToString(dynamic color) {
    // Store color as string representation
    if (color.toString().contains('Color(0xff')) {
      return color.toString(); // Already a Color string
    }
    return 'Color(0xff3498db)'; // Default blue
  }

  String _iconToString(dynamic icon) {
    // Store icon as codePoint string
    if (icon is int) {
      return icon.toString(); // Already codePoint
    }
    return '0'; // Default
  }

  // Convert database map to app map
  Map<String, dynamic> _dbMapToAppMap(Map<String, dynamic> dbMap) {
    return {
      'id': dbMap['id'],
      'title': dbMap['title'],
      'description': dbMap['description'],
      'dueDate': dbMap['due_date'],
      'category': dbMap['category'],
      'categoryColor': _stringToColor(dbMap['category_color']),
      'categoryIcon': _stringToIcon(dbMap['category_icon']),
      'completed': dbMap['completed'] == 1,
    };
  }

  // Convert string back to Color
  dynamic _stringToColor(String colorString) {
    // For now, return default colors based on category
    // We'll handle this in the UI layer
    return colorString;
  }

  // Convert string back to IconData
  dynamic _stringToIcon(String iconString) {
    // For now, return default icons based on category
    // We'll handle this in the UI layer
    return iconString;
  }

  // Get all tasks converted to app format
  Future<List<Map<String, dynamic>>> getTasksForApp() async {
    final dbTasks = await getTasks();
    return dbTasks.map(_dbMapToAppMap).toList();
  }
}
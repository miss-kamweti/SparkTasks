import 'package:flutter/material.dart';
import 'screens/add_task_screen.dart';
import 'database/database_helper.dart';

void main() {
  runApp(SparkTasksApp());
}

class SparkTasksApp extends StatelessWidget {
  const SparkTasksApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SparkTasks',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const TaskListScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  List<Map<String, dynamic>> _tasks = [];
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() {
      _isLoading = true;
    });
    
    final tasks = await _databaseHelper.getTasksForApp();
    setState(() {
      _tasks = tasks;
      _isLoading = false;
    });
  }

  void _addNewTask() {
    showDialog(
      context: context,
      builder: (context) => AddTaskScreen(
        onSave: (newTask) async {
          // Save to database first
          final taskId = await _databaseHelper.insertTask(newTask);
          
          // Then update UI
          setState(() {
            _tasks.insert(0, {
              'id': taskId,
              'title': newTask['title'],
              'description': newTask['description'],
              'dueDate': newTask['dueDate'],
              'category': newTask['category'],
              'categoryColor': newTask['categoryColor'],
              'categoryIcon': newTask['categoryIcon'],
              'completed': false,
            });
          });
        },
      ),
    );
  }

  void _deleteTask(int id) async {
    // Delete from database first
    await _databaseHelper.deleteTask(id);
    
    // Then update UI
    setState(() {
      _tasks.removeWhere((task) => task['id'] == id);
    });
  }

  void _toggleTask(int id) async {
    // Find the task
    final taskIndex = _tasks.indexWhere((task) => task['id'] == id);
    if (taskIndex == -1) return;
    
    final newCompletedState = !_tasks[taskIndex]['completed'];
    
    // Update database first
    await _databaseHelper.toggleTaskCompletion(id, newCompletedState);
    
    // Then update UI
    setState(() {
      _tasks[taskIndex]['completed'] = newCompletedState;
    });
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'No due date';
    final date = DateTime.parse(dateString);
    return 'Due: ${date.day}/${date.month}/${date.year}';
  }

  Color _getDueDateColor(String? dateString) {
    if (dateString == null) return Colors.grey;
    
    final dueDate = DateTime.parse(dateString);
    final today = DateTime.now();
    final difference = dueDate.difference(today).inDays;
    
    if (dueDate.isBefore(DateTime(today.year, today.month, today.day))) {
      return Colors.red; // Overdue
    } else if (difference == 0) {
      return Colors.orange; // Due today
    } else if (difference <= 3) {
      return Colors.orange; // Due soon (within 3 days)
    } else {
      return Colors.green; // Not urgent
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SparkTasks'),
        backgroundColor: Colors.blue,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              // We'll add category filtering later
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _tasks.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.task, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No tasks yet!',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Tap the + button to add your first task',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _tasks.length,
                  itemBuilder: (context, index) {
                    final task = _tasks[index];
                    return Card(
                      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: ListTile(
                        leading: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              task['categoryIcon'],
                              color: task['categoryColor'],
                              size: 20,
                            ),
                          ],
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                task['title'],
                                style: TextStyle(
                                  decoration: task['completed'] 
                                      ? TextDecoration.lineThrough 
                                      : TextDecoration.none,
                                ),
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: task['categoryColor'].withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                task['category'],
                                style: TextStyle(
                                  fontSize: 10,
                                  color: task['categoryColor'],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (task['description'] != null && task['description'].isNotEmpty)
                              Text(
                                task['description']!,
                                style: TextStyle(fontSize: 12),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              _formatDate(task['dueDate']),
                              style: TextStyle(
                                fontSize: 11,
                                color: _getDueDateColor(task['dueDate']),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: task['completed'],
                              onChanged: (value) => _toggleTask(task['id']),
                            ),
                            IconButton(
                              icon: Icon(Icons.delete, color: Colors.red, size: 20),
                              onPressed: () => _deleteTask(task['id']),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addNewTask,
        backgroundColor: Colors.blue,
        child: Icon(Icons.add),
      ),
    );
  }
}
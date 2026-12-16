import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/task_card.dart';
import 'add_task_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _priorityFilter = 'All';
  String _statusFilter = 'All'; // All, Pending, Completed

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final primary = Theme.of(context).colorScheme.primary;
    final width = MediaQuery.sizeOf(context).width;
    final gridColumns =
        width < 600 ? 2 : (width / 300).floor().clamp(2, 5).toInt();

    return Scaffold(
      appBar: AppBar(
        title: Text('My Tasks', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(
                themeProvider.gridView ? Icons.view_list : Icons.grid_view),
            tooltip: themeProvider.gridView ? 'List View' : 'Grid View',
            onPressed: () => themeProvider.setGridView(!themeProvider.gridView),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(115),
          child: Column(
            children: [
              // Search input
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search tasks by title or category…',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  style: TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(height: 8),

              // Filter chips (Status & Priority)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    // Status filters
                    _statusChip('All'),
                    const SizedBox(width: 6),
                    _statusChip('Pending'),
                    const SizedBox(width: 6),
                    _statusChip('Completed'),

                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      height: 20,
                      width: 1,
                      color: Colors.grey.withValues(alpha: 0.3),
                    ),

                    // Priority filters
                    _priorityChip('All'),
                    const SizedBox(width: 6),
                    _priorityChip('High'),
                    const SizedBox(width: 6),
                    _priorityChip('Medium'),
                    const SizedBox(width: 6),
                    _priorityChip('Low'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      body: Consumer<TaskProvider>(
        builder: (context, provider, child) {
          if (provider.isLoadingUserData) {
            return const Center(child: CircularProgressIndicator());
          }
          var tasks = provider.getFilteredTasks(
              query: _searchQuery, filter: _priorityFilter);

          if (_statusFilter == 'Pending') {
            tasks = tasks.where((t) => !t.isCompleted).toList();
          } else if (_statusFilter == 'Completed') {
            tasks = tasks.where((t) => t.isCompleted).toList();
          }

          if (tasks.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search_off,
                        size: 64, color: Colors.grey.withValues(alpha: 0.4)),
                    const SizedBox(height: 16),
                    Text('No matching tasks found',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey)),
                    const SizedBox(height: 4),
                    Text('Try adjusting your search query or filters.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }

          if (themeProvider.gridView) {
            return GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: gridColumns,
                mainAxisExtent: width < 600 ? 220 : 230,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: tasks.length,
              itemBuilder: (context, index) =>
                  TaskCard(task: tasks[index], gridLayout: true),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 80),
            itemCount: tasks.length,
            itemBuilder: (context, index) => TaskCard(task: tasks[index]),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const AddTaskScreen()),
        ),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _statusChip(String label) {
    final selected = _statusFilter == label;
    final primary = Theme.of(context).colorScheme.primary;
    return ChoiceChip(
      label: Text(label,
          style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
      selected: selected,
      selectedColor: primary.withValues(alpha: 0.2),
      onSelected: (_) => setState(() => _statusFilter = label),
    );
  }

  Widget _priorityChip(String label) {
    final selected = _priorityFilter == label;
    final primary = Theme.of(context).colorScheme.primary;
    return ChoiceChip(
      label: Text(label == 'All' ? 'All Priorities' : label,
          style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
      selected: selected,
      selectedColor: primary.withValues(alpha: 0.2),
      onSelected: (_) => setState(() => _priorityFilter = label),
    );
  }
}

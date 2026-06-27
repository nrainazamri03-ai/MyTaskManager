import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'add_task_page.dart';
import 'edit_task_page.dart';

class TaskListPage extends StatelessWidget {
  const TaskListPage({super.key});

  static const Color _primary = Color(0xFFFF8C5A);
  static const Color _teal = Color(0xFF1FB7A6);
  static const Color _dark = Color(0xFF2F2D39);
  static const Color _muted = Color(0xFF9A96A3);

  // Toggle the completed status of a task.
  void _toggleCompleted(String taskId, bool value) {
    FirebaseFirestore.instance
        .collection('tasks')
        .doc(taskId)
        .update({'completed': value});
  }

  void _confirmDelete(BuildContext context, String taskId) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Delete Task'),
          content: const Text('Are you sure you want to delete this task?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                FirebaseFirestore.instance
                    .collection('tasks')
                    .doc(taskId)
                    .delete();
                Navigator.pop(dialogContext);
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatTime(DateTime dt) {
    final int hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final String minute = dt.minute.toString().padLeft(2, '0');
    final String period = dt.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final User user = FirebaseAuth.instance.currentUser!;
    final String userId = user.uid;
    final String email = user.email ?? 'User';

    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('tasks')
              .where('userId', isEqualTo: userId)
              .snapshots(),
          builder: (context, snapshot) {
            final List<QueryDocumentSnapshot> tasks = snapshot.data?.docs ?? [];

            // Pending first, completed below; newest first within each group.
            tasks.sort((a, b) {
              final aData = a.data() as Map<String, dynamic>;
              final bData = b.data() as Map<String, dynamic>;
              final bool aDone = aData['completed'] == true;
              final bool bDone = bData['completed'] == true;
              if (aDone != bDone) return aDone ? 1 : -1;
              final Timestamp? aTime = aData['createdAt'] as Timestamp?;
              final Timestamp? bTime = bData['createdAt'] as Timestamp?;
              if (aTime == null || bTime == null) return 0;
              return bTime.compareTo(aTime);
            });

            final int total = tasks.length;
            final int completed = tasks
                .where((d) =>
                    (d.data() as Map<String, dynamic>)['completed'] == true)
                .length;
            final int pending = total - completed;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(email),
                _buildSummary(total, completed, pending),
                const SizedBox(height: 8),
                Expanded(
                  child: snapshot.connectionState == ConnectionState.waiting
                      ? const Center(child: CircularProgressIndicator())
                      : tasks.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 4, 20, 100),
                              itemCount: tasks.length,
                              itemBuilder: (context, index) =>
                                  _buildTaskCard(context, tasks[index]),
                            ),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        elevation: 2,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddTaskPage()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Task',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildHeader(String email) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Hello,',
                    style: TextStyle(fontSize: 15, color: _muted)),
                const SizedBox(height: 2),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _dark,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.logout, color: _primary),
              tooltip: 'Logout',
              onPressed: () => FirebaseAuth.instance.signOut(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(int total, int completed, int pending) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _summaryCard('Total', total, Icons.list_alt_rounded,
              const Color(0xFFFFE3D3), _primary),
          const SizedBox(width: 12),
          _summaryCard('Done', completed, Icons.check_circle_rounded,
              const Color(0xFFD4F3EE), _teal),
          const SizedBox(width: 12),
          _summaryCard('Pending', pending, Icons.timelapse_rounded,
              const Color(0xFFFFF0CF), const Color(0xFFE0A100)),
        ],
      ),
    );
  }

  Widget _summaryCard(
      String label, int value, IconData icon, Color bg, Color fg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Icon(icon, color: fg, size: 26),
            const SizedBox(height: 8),
            Text('$value',
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold, color: fg)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 13, color: _dark)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: const BoxDecoration(
              color: Color(0xFFFFE3D3),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.inbox_rounded, size: 64, color: _primary),
          ),
          const SizedBox(height: 20),
          const Text('No tasks yet',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: _dark)),
          const SizedBox(height: 8),
          const Text('Tap “Add Task” to create your first one.',
              style: TextStyle(color: _muted)),
        ],
      ),
    );
  }

  Widget _buildTaskCard(BuildContext context, QueryDocumentSnapshot task) {
    final Map<String, dynamic> data = task.data() as Map<String, dynamic>;
    final String title = data['title'] ?? '';
    final String description = data['description'] ?? '';
    final bool completed = data['completed'] == true;
    final Timestamp? createdAt = data['createdAt'] as Timestamp?;
    final DateTime? created = createdAt?.toDate();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: completed ? const Color(0xFFF1F0F3) : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: completed,
              activeColor: _teal,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
              onChanged: (value) => _toggleCompleted(task.id, value ?? false),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: completed ? _muted : _dark,
                      decoration: completed
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 14,
                        color: completed ? _muted : const Color(0xFF6E6A77),
                      ),
                    ),
                  ],
                  if (created != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            size: 13, color: _muted),
                        const SizedBox(width: 4),
                        Text(_formatDate(created),
                            style:
                                const TextStyle(fontSize: 12, color: _muted)),
                        const SizedBox(width: 12),
                        const Icon(Icons.access_time_rounded,
                            size: 13, color: _muted),
                        const SizedBox(width: 4),
                        Text(_formatTime(created),
                            style:
                                const TextStyle(fontSize: 12, color: _muted)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              children: [
                _actionButton(
                  icon: Icons.edit_outlined,
                  color: _primary,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditTaskPage(
                          taskId: task.id,
                          currentTitle: title,
                          currentDescription: description,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _actionButton(
                  icon: Icons.delete_outline,
                  color: Colors.red,
                  onTap: () => _confirmDelete(context, task.id),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}

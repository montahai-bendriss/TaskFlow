import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:taskflow_front/models/tache.dart';
import 'package:taskflow_front/services/api_service.dart';
import 'package:taskflow_front/utils/auth_manager.dart';
import 'package:taskflow_front/screens/auth_screen.dart';
import 'package:taskflow_front/widgets/task_form.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  _CalendarScreenState createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  List<Tache> _tasks = [];
  late final ValueNotifier<List<Tache>> _selectedDayTasks;
  Map<DateTime, List<Tache>> _tasksByDay = {};

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _selectedDayTasks = ValueNotifier(_getTasksForDay(_selectedDay!));

    _loadTasks();
  }

  @override
  void dispose() {
    _selectedDayTasks.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authManager = Provider.of<AuthManager>(context, listen: false);
      final apiService = ApiService();

      if (authManager.token != null) {
        final fetchedTasks = await apiService.getTaches(authManager.token!);

        _tasks = fetchedTasks;
        _tasksByDay = _mapTasksByDay(_tasks);

        if (_selectedDay != null) {
          _selectedDayTasks.value = _getTasksForDay(_selectedDay!);
        }

      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const AuthScreen()),
                  (Route<dynamic> route) => false,
            );
          }
        });
        _errorMessage = 'Utilisateur non authentifié. Veuillez vous reconnecter.';
        _tasks = [];
        _tasksByDay = {};
        _selectedDayTasks.value = [];
      }

    } catch (e) {
      String errorMessage = e.toString();
      if (errorMessage.startsWith('Exception: ')) {
        errorMessage = errorMessage.substring('Exception: '.length);
      } else if (errorMessage.startsWith('Error: ')) {
        errorMessage = errorMessage.substring('Error: '.length);
      }
      _errorMessage = 'Erreur lors du chargement des tâches: $errorMessage';
      _tasks = [];
      _tasksByDay = {};
      _selectedDayTasks.value = [];

    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Map<DateTime, List<Tache>> _mapTasksByDay(List<Tache> tasks) {
    final Map<DateTime, List<Tache>> map = {};
    for (final task in tasks) {
      if (task.dateLimite != null) {
        // Use UTC to avoid timezone issues with date-only comparisons
        final day = DateTime.utc(task.dateLimite!.year, task.dateLimite!.month, task.dateLimite!.day);
        if (map[day] == null) {
          map[day] = [];
        }
        map[day]!.add(task);
      }
    }
    return map;
  }

  List<Tache> _getTasksForDay(DateTime day) {
    // Get date part only for the query (using UTC for consistency with mapping)
    final dayDateOnly = DateTime.utc(day.year, day.month, day.day);
    final tasks = _tasksByDay[dayDateOnly] ?? [];
    // Optional: Add sorting here if needed
    return tasks;
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    // isSameDay is a helper from table_calendar to compare dates ignoring time
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
      });
      _selectedDayTasks.value = _getTasksForDay(selectedDay);
    }
  }

  void _showTaskForm({Tache? tache}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Builder(
            builder: (BuildContext innerContext) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(innerContext).viewInsets.bottom,
                ),
                child: TaskForm(
                  tache: tache,
                  onSave: () {
                    _loadTasks();
                    Navigator.pop(innerContext);
                  },
                ),
              );
            }
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendrier des Tâches'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 60, color: Colors.redAccent),
              const SizedBox(height: 10),
              Text(
                'Erreur de chargement:',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.redAccent, fontSize: 18),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.redAccent, fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadTasks,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      )
          : Column(
        children: [
          TableCalendar<Tache>(
            firstDay: DateTime.utc(2000, 1, 1),
            lastDay: DateTime.utc(2050, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            calendarFormat: _calendarFormat,
            eventLoader: _getTasksForDay,
            startingDayOfWeek: StartingDayOfWeek.monday,
            onDaySelected: _onDaySelected,
            onFormatChanged: (format) {
              setState(() {
                _calendarFormat = format;
              });
            },
            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
            },
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                shape: BoxShape.circle,
              ),
              markerDecoration: const BoxDecoration(
                color: Colors.deepOrange,
                shape: BoxShape.circle,
              ),
              weekendTextStyle: const TextStyle(color: Colors.red),
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: true,
              titleCentered: true,
              titleTextStyle: Theme.of(context).textTheme.titleMedium!,
            ),
          ),
          const SizedBox(height: 8.0),
          Expanded(
            child: ValueListenableBuilder<List<Tache>>(
              valueListenable: _selectedDayTasks,
              builder: (context, tasks, _) {
                if (tasks.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.task_alt_outlined, size: 50, color: Colors.grey),
                        SizedBox(height: 10),
                        Text(
                          _selectedDay != null && isSameDay(_selectedDay!, DateTime.now())
                              ? 'Aucune tâche pour aujourd\'hui !'
                              : 'Aucune tâche pour cette date.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final tache = tasks[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                      elevation: 1,
                      child: ListTile(
                        leading: Icon(
                          tache.terminee ? Icons.check_circle_outline : Icons.circle_outlined,
                          color: tache.terminee ? Colors.green : Theme.of(context).primaryColor,
                        ),
                        title: Text(
                          tache.titre,
                          style: TextStyle(
                            decoration: tache.terminee ? TextDecoration.lineThrough : TextDecoration.none,
                            fontWeight: FontWeight.bold,
                            color: tache.terminee ? Colors.grey : Colors.black87,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (tache.description != null && tache.description!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4.0),
                                child: Text(
                                  tache.description!,
                                  style: TextStyle(color: Colors.grey[700]),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            Text(
                              'Priorité: ${tache.priorite} | Catégorie: ${tache.categorie ?? 'N/A'}',
                              style: TextStyle(color: Colors.grey[700], fontSize: 13),
                            ),
                            // --- FIX: Ensure correct conditional widget rendering ---
                            // This block was likely the source of the syntax error.
                            // The structure `if (...) widget else if (...) widget` is valid in lists,
                            // but let's ensure no typos or missing commas were present.
                            if (tache.dateLimite != null) // Check if dateLimit exists
                              Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(
                                  // Show time if it's not midnight, otherwise just the date
                                  (tache.dateLimite!.hour != 0 || tache.dateLimite!.minute != 0 || tache.dateLimite!.second != 0)
                                      ? 'Échéance: ${DateFormat('dd/MM/yyyy HH:mm').format(tache.dateLimite!)}'
                                      : 'Échéance: ${DateFormat('dd/MM/yyyy').format(tache.dateLimite!)}',
                                  style: TextStyle(
                                    color: tache.dateLimite!.isBefore(DateTime.now()) && !tache.terminee ? Colors.redAccent : Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            // --- END FIX ---
                          ],
                        ),
                        onTap: () {
                          _showTaskForm(tache: tache);
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}
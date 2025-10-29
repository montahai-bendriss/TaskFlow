import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:taskflow_front/models/tache.dart';
import 'package:taskflow_front/services/api_service.dart';
import 'package:taskflow_front/utils/auth_manager.dart';
import 'package:taskflow_front/widgets/task_form.dart'; // Assuming TaskForm is in this path
import 'package:taskflow_front/screens/stats_screen.dart'; // Import the stats screen
import 'package:taskflow_front/screens/calendar_screen.dart'; // Import the calendar screen
import 'package:intl/intl.dart'; // For date formatting
import 'package:taskflow_front/screens/auth_screen.dart'; // Import AuthScreen

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  _TaskListScreenState createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  // Future that will hold the list of tasks.
  late Future<List<Tache>> _tasksFuture;

  @override
  void initState() {
    super.initState();
    // Load tasks when the screen initializes.
    _loadTasks();
  }

  // Function to load tasks from the API.
  void _loadTasks() {
    print('TaskListScreen: _loadTasks() started'); // Log
    // Get the AuthManager and ApiService instances.
    // listen: false for AuthManager as we just need the token, not to rebuild on state changes here.
    final authManager = Provider.of<AuthManager>(context, listen: false);
    final apiService = ApiService();

    // Check if the token is available before attempting to fetch tasks.
    if (authManager.token != null) {
      // Update the state to trigger the FutureBuilder with the new Future.
      setState(() {
        _tasksFuture = apiService.getTaches(authManager.token!);
      });
      print('TaskListScreen: Fetching tasks with token'); // Log
    } else {
      // If the token is null, set the future to an error state.
      print('TaskListScreen: Token is null, cannot fetch tasks.'); // Log
      setState(() {
        _tasksFuture = Future.error('Utilisateur non authentifié');
      });
      // If token is missing, navigate back to the authentication screen.
      // Use addPostFrameCallback to ensure context is valid for navigation.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) { // Check if the widget is still mounted
          print('TaskListScreen: Token missing, navigating back to AuthScreen'); // Log
          // Use rootNavigator: true to ensure navigation from the top of the stack
          Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const AuthScreen()),
                (Route<dynamic> route) => false, // Remove all routes below AuthScreen
          );
        }
      });
    }
  }

  // Function to show the task form for adding or editing a task.
  void _showTaskForm({Tache? tache}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Allows the bottom sheet to take full height if needed
      builder: (context) {
        // Wrap the form in a Padding to adjust for the keyboard.
        // Use a Builder to get a separate context for the ScaffoldMessenger
        return Builder(
            builder: (BuildContext innerContext) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(innerContext).viewInsets.bottom,
                ),
                // Pass the inner context to TaskForm if it needs access to ScaffoldMessenger
                // or use the root context if that's sufficient. Using innerContext is safer
                // within a modal. Let's stick to the context from the builder.
                child: TaskForm(
                  tache: tache, // Pass the existing task if in edit mode
                  onSave: () {
                    // Callback function executed after a task is saved.
                    // Reload tasks to update the list and close the bottom sheet.
                    _loadTasks();
                    Navigator.pop(innerContext); // Pop using the inner context
                  },
                ),
              );
            }
        );
      },
    );
  }


  // Function to toggle the completion status of a task.
  Future<void> _toggleTaskCompletion(Tache tache) async {
    print('TaskListScreen: Toggling task completion for ID: ${tache.id}'); // Log
    final authManager = Provider.of<AuthManager>(context, listen: false);
    final apiService = ApiService();

    if (authManager.token != null) {
      // Create an updated Tache object with the toggled completion status.
      final updatedTask = Tache(
        id: tache.id,
        utilisateur: tache.utilisateur,
        titre: tache.titre,
        description: tache.description,
        dateLimite: tache.dateLimite,
        priorite: tache.priorite,
        categorie: tache.categorie,
        terminee: !tache.terminee, // Invert the 'terminee' status
        createdAt: tache.createdAt,
        updatedAt: DateTime.now(), // Update the updatedAt timestamp
      );
      try {
        // Call the API to update the task.
        await apiService.updateTache(authManager.token!, tache.id, updatedTask);
        print('TaskListScreen: Task completion toggled successfully'); // Log
        _loadTasks(); // Reload tasks to update the UI
      } catch (e) {
        print('TaskListScreen: Error toggling task completion: $e'); // Log error
        // Show an error message to the user.
        String errorMessage = e.toString();
        if (errorMessage.startsWith('Exception: ')) {
          errorMessage = errorMessage.substring('Exception: '.length);
        } else if (errorMessage.startsWith('Error: ')) {
          errorMessage = errorMessage.substring('Error: '.length);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la mise à jour: $errorMessage'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } else {
      print('TaskListScreen: Token is null, cannot toggle task completion.'); // Log
      // Handle case where token is missing (should be rare if AuthWrapper works)
      _loadTasks(); // Attempt to reload, which should trigger re-auth
    }
  }

  // Function to delete a task.
  Future<void> _deleteTask(String taskId) async {
    print('TaskListScreen: Deleting task with ID: $taskId'); // Log
    final authManager = Provider.of<AuthManager>(context, listen: false);
    final apiService = ApiService();

    if (authManager.token != null) {
      try {
        // Call the API to delete the task.
        await apiService.supprimerTache(authManager.token!, taskId);
        print('TaskListScreen: Task deleted successfully'); // Log
        _loadTasks(); // Reload tasks to update the UI
        // Show a success message.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tâche supprimée avec succès'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        print('TaskListScreen: Error deleting task: $e'); // Log error
        // Show an error message to the user.
        String errorMessage = e.toString();
        if (errorMessage.startsWith('Exception: ')) {
          errorMessage = errorMessage.substring('Exception: '.length);
        } else if (errorMessage.startsWith('Error: ')) {
          errorMessage = errorMessage.substring('Error: '.length);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la suppression: $errorMessage'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } else {
      print('TaskListScreen: Token is null, cannot delete task.'); // Log
      // Handle case where token is missing
      _loadTasks(); // Attempt to reload, which should trigger re-auth
    }
  }


  @override
  Widget build(BuildContext context) {
    // Get the AuthManager instance to access user info (like name) and logout method.
    final authManager = Provider.of<AuthManager>(context);

    // Build the UI for the task list screen.
    return Scaffold(
      appBar: AppBar(
        title: Text('Mes Tâches${authManager.userName != null ? ' (${authManager.userName})' : ''}'), // Display user name if available
        actions: [
          // Button to navigate to the Calendar screen.
          IconButton(
            icon: const Icon(Icons.calendar_today_outlined),
            tooltip: 'Calendrier',
            onPressed: () {
              print('TaskListScreen: Calendar button pressed'); // Log
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CalendarScreen()),
              );
            },
          ),
          // Button to navigate to the Statistics screen.
          IconButton(
            icon: const Icon(Icons.graphic_eq_outlined),
            tooltip: 'Statistiques',
            onPressed: () {
              print('TaskListScreen: Stats button pressed'); // Log
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const StatsScreen()),
              );
            },
          ),
          // Button to log out the user.
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
            onPressed: () async {
              print('TaskListScreen: Logout button pressed'); // Log
              final authManager = Provider.of<AuthManager>(context, listen: false);
              await authManager.logout(); // Call the logout method

              // Navigate back to AuthScreen after logout
              // Use pushAndRemoveUntil with rootNavigator to clear the stack
              if (mounted) { // Check if the widget is still mounted
                print('TaskListScreen: Navigating back to AuthScreen after logout'); // Log
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const AuthScreen()),
                      (Route<dynamic> route) => false, // Remove all routes below AuthScreen
                );
              }
            },
          ),
        ],
      ),
      // FutureBuilder to handle the asynchronous loading of tasks.
      body: FutureBuilder<List<Tache>>(
        future: _tasksFuture, // The future that provides the task data
        builder: (context, snapshot) {
          // Check the state of the future.
          if (snapshot.connectionState == ConnectionState.waiting) {
            // Show a loading indicator while waiting for the data.
            print('TaskListScreen: FutureBuilder - ConnectionState.waiting'); // Log
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            // Show an error message if the future completed with an error.
            print('TaskListScreen: FutureBuilder - hasError: ${snapshot.error}'); // Log
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column( // Use Column for better layout
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 60, color: Colors.redAccent), // Error icon
                    const SizedBox(height: 10),
                    Text(
                      'Erreur lors du chargement des tâches:',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.redAccent, fontSize: 18),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(), // Display the error message
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.redAccent, fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton( // Add a retry button
                      onPressed: _loadTasks,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            // Show a message if no tasks are found.
            print('TaskListScreen: FutureBuilder - No data or empty list'); // Log
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.task_alt_outlined, size: 60, color: Colors.grey),
                  SizedBox(height: 10),
                  Text(
                    'Aucune tâche trouvée.',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  Text(
                    'Appuyez sur le bouton "+" pour en créer une !',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            );
          } else {
            // If the future completed successfully and has data, display the list of tasks.
            print('TaskListScreen: FutureBuilder - Data loaded successfully'); // Log
            final taches = snapshot.data!;
            return ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: taches.length,
              itemBuilder: (context, index) {
                final tache = taches[index];
                // Build a Card for each task item.
                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 8.0), // Adjust margin
                  child: ListTile(
                    // Checkbox to mark task as completed.
                    leading: Checkbox(
                      value: tache.terminee,
                      onChanged: (bool? value) {
                        if (value != null) {
                          _toggleTaskCompletion(tache); // Toggle completion status on change
                        }
                      },
                      activeColor: Colors.green, // Color when checked
                    ),
                    // Task title.
                    title: Text(
                      tache.titre,
                      style: TextStyle(
                        decoration: tache.terminee ? TextDecoration.lineThrough : TextDecoration.none, // Strikethrough if completed
                        fontWeight: FontWeight.bold,
                        color: tache.terminee ? Colors.grey : Colors.black87, // Grey out if completed
                      ),
                    ),
                    // Task details (description, deadline, priority, category).
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (tache.description != null && tache.description!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              tache.description!,
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                          ),
                        if (tache.dateLimite != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              'Échéance: ${DateFormat('dd/MM/yyyy').format(tache.dateLimite!)}',
                              style: TextStyle(
                                color: tache.dateLimite!.isBefore(DateTime.now()) && !tache.terminee ? Colors.redAccent : Colors.grey[600], // Red if overdue and not completed
                                fontWeight: tache.dateLimite!.isBefore(DateTime.now()) && !tache.terminee ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          // Use the capitalize extension defined below (if available)
                          // If not using the extension, just use tache.priorite
                          child: Text('Priorité: ${tache.priorite}', style: TextStyle(color: Colors.grey[600])), // Assuming priorite is a String
                        ),
                        if (tache.categorie != null && tache.categorie!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text('Catégorie: ${tache.categorie}', style: TextStyle(color: Colors.grey[600])),
                          ),
                      ],
                    ),
                    // Action buttons (Edit and Delete).
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min, // Make the row take minimum space
                      children: [
                        // Edit button.
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, color: Colors.blueGrey),
                          tooltip: 'Modifier',
                          onPressed: () {
                            _showTaskForm(tache: tache); // Open form in edit mode
                          },
                        ),
                        // Delete button.
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          tooltip: 'Supprimer',
                          onPressed: () {
                            // Show a confirmation dialog before deleting.
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Supprimer la tâche ?'),
                                content: Text('Voulez-vous vraiment supprimer "${tache.titre}" ?'),
                                actions: [
                                  // Cancel button.
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Annuler'),
                                  ),
                                  // Confirm delete button.
                                  TextButton(
                                    onPressed: () {
                                      _deleteTask(tache.id); // Delete the task
                                      Navigator.pop(context); // Close the dialog
                                    },
                                    child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    // Optional: Tap on the list tile to open the edit form.
                    onTap: () {
                      _showTaskForm(tache: tache); // Open form in edit mode
                    },
                  ),
                );
              },
            );
          }
        },
      ),
      // Floating action button to add a new task.
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showTaskForm(); // Open form to add a new task
        },
        tooltip: 'Ajouter une tâche',
        child: const Icon(Icons.add),
      ),
    );
  }
}
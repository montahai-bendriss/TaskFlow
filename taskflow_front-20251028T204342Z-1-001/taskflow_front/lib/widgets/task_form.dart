import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:taskflow_front/models/tache.dart';
import 'package:taskflow_front/services/api_service.dart';
import 'package:taskflow_front/utils/auth_manager.dart';
import 'package:intl/intl.dart'; // For date formatting

class TaskForm extends StatefulWidget {
  // The task to be edited (null if creating a new task).
  final Tache? tache;
  // Callback function to be called after a task is successfully saved.
  final VoidCallback onSave;

  const TaskForm({super.key, this.tache, required this.onSave});

  @override
  _TaskFormState createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  // GlobalKey for the form.
  final _formKey = GlobalKey<FormState>();

  // Controllers for text input fields.
  final TextEditingController _titreController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _categorieController = TextEditingController();

  // State variables for form inputs.
  DateTime? _selectedDate; // For the deadline
  String _selectedPriorite = 'moyenne'; // Default priority
  bool _isTerminee = false; // Task completion status

  // State variable for loading indicator during save.
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill the form fields if a task is provided (edit mode).
    if (widget.tache != null) {
      _titreController.text = widget.tache!.titre;
      _descriptionController.text = widget.tache!.description ?? '';
      _categorieController.text = widget.tache!.categorie ?? '';
      _selectedDate = widget.tache!.dateLimite;
      _selectedPriorite = widget.tache!.priorite;
      _isTerminee = widget.tache!.terminee;
    }
  }

  @override
  void dispose() {
    // Clean up the controllers when the widget is disposed.
    _titreController.dispose();
    _descriptionController.dispose();
    _categorieController.dispose();
    super.dispose();
  }

  // Function to show a date picker and select a date.
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(), // Use selected date or current date
      firstDate: DateTime.now(), // Allow dates from now
      lastDate: DateTime(2101), // Allow dates up to year 2101
    );
    // If a date was picked and is different from the current selection, update the state.
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  // Function to save the task (create or update).
  Future<void> _saveTask() async {
    // Validate the form fields.
    if (_formKey.currentState!.validate()) {
      // If the form is valid, proceed with saving.

      // Show the loading indicator.
      setState(() {
        _isLoading = true;
      });

      // Get instances of AuthManager and ApiService.
      // listen: false is used for AuthManager.
      final authManager = Provider.of<AuthManager>(context, listen: false);
      final apiService = ApiService();

      // Check if the user is authenticated and user ID is available.
      if (authManager.token == null || authManager.userId == null) {
        print('TaskForm: Cannot save task, user not authenticated or userId missing.'); // Log
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur: Utilisateur non authentifié')),
        );
        // Hide loading indicator and return.
        if (mounted) {
          setState(() { _isLoading = false; });
        }
        return;
      }

      // Create a Tache object from the form data.
      final tacheToSave = Tache(
        // If in edit mode, use the existing task's ID. If creating, backend will assign ID.
        // Providing an ID for creation might be ignored by the backend but is needed for the model.
        id: widget.tache?.id ?? '',
        utilisateur: authManager.userId!, // Associate the task with the current user
        titre: _titreController.text.trim(), // Trim whitespace
        description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(), // Use null if description is empty after trimming
        dateLimite: _selectedDate,
        priorite: _selectedPriorite,
        categorie: _categorieController.text.trim().isEmpty ? null : _categorieController.text.trim(), // Use null if category is empty after trimming
        terminee: _isTerminee,
        // createdAt is managed by the backend, but include for model consistency if needed
        createdAt: widget.tache?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(), // Set updatedAt to now
      );

      try {
        if (widget.tache == null) {
          // Mode: Create new task.
          print('TaskForm: Creating new task'); // Log
          await apiService.creerTache(authManager.token!, tacheToSave);
          print('TaskForm: Task created successfully'); // Log
          // Show a success message.
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tâche créée avec succès'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          // Mode: Update existing task.
          print('TaskForm: Updating task with ID: ${widget.tache!.id}'); // Log
          await apiService.updateTache(authManager.token!, widget.tache!.id, tacheToSave);
          print('TaskForm: Task updated successfully'); // Log
          // Show a success message.
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tâche mise à jour avec succès'),
              backgroundColor: Colors.green,
            ),
          );
        }
        // Call the onSave callback to notify the parent widget (TaskListScreen) to reload tasks.
        widget.onSave();
      } catch (e) {
        // Catch any exceptions during the API call.
        print('TaskForm: Error saving task: $e'); // Log error
        // Show an error message to the user.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la sauvegarde: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      } finally {
        // Always hide the loading indicator.
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Build the UI for the task form (used in a modal bottom sheet).
    return Container(
      padding: const EdgeInsets.all(24.0),
      // Use a Column to arrange the title, close button, and form content.
      child: Column(
        mainAxisSize: MainAxisSize.min, // Make the column take minimum space needed
        crossAxisAlignment: CrossAxisAlignment.stretch, // Stretch children horizontally
        children: [
          // Row for the title and close button.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Title based on whether it's create or edit mode.
              Text(
                widget.tache == null ? 'Ajouter une tâche' : 'Modifier la tâche',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              // Close button to dismiss the bottom sheet.
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 24), // Vertical spacing

          // The Form widget containing input fields.
          Form(
            key: _formKey, // Associate the form key
            child: Column(
              mainAxisSize: MainAxisSize.min, // Make the column take minimum space needed
              children: <Widget>[
                // Title input field.
                TextFormField(
                  controller: _titreController,
                  decoration: const InputDecoration(
                    labelText: 'Titre*',
                    prefixIcon: Icon(Icons.title_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez entrer un titre';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16), // Vertical spacing

                // Description input field.
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                  maxLines: 3, // Allow multiple lines for description
                ),
                const SizedBox(height: 16), // Vertical spacing

                // Date limit input field with a date picker.
                GestureDetector(
                  onTap: () => _selectDate(context), // Call _selectDate on tap
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date limite',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        // Display selected date or a placeholder text.
                        Text(
                          _selectedDate == null
                              ? 'Sélectionner une date'
                              : DateFormat('dd/MM/yyyy').format(_selectedDate!),
                        ),
                        const Icon(Icons.arrow_drop_down), // Dropdown icon
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16), // Vertical spacing

                // Priority dropdown field.
                DropdownButtonFormField<String>(
                  value: _selectedPriorite,
                  decoration: const InputDecoration(
                    labelText: 'Priorité',
                    prefixIcon: Icon(Icons.priority_high_outlined),
                  ),
                  items: ['basse', 'moyenne', 'haute'].map((String priorite) {
                    return DropdownMenuItem<String>(
                      value: priorite,
                      child: Text(priorite.capitalize()), // Display capitalized priority
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _selectedPriorite = newValue;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16), // Vertical spacing

                // Category input field.
                TextFormField(
                  controller: _categorieController,
                  decoration: const InputDecoration(
                    labelText: 'Catégorie',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                ),
                const SizedBox(height: 16), // Vertical spacing

                // Checkbox for task completion (only shown in edit mode).
                if (widget.tache != null)
                  Row(
                    children: [
                      Checkbox(
                        value: _isTerminee,
                        onChanged: (bool? value) {
                          if (value != null) {
                            setState(() {
                              _isTerminee = value;
                            });
                          }
                        },
                        activeColor: Colors.green,
                      ),
                      const Text('Terminée'),
                    ],
                  ),
                const SizedBox(height: 24), // Vertical spacing

                // Save button (shows loading indicator when _isLoading is true).
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton(
                  onPressed: _saveTask, // Call _saveTask on press
                  child: Text(widget.tache == null ? 'Ajouter' : 'Sauvegarder'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Extension to capitalize the first letter of a string.
extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}

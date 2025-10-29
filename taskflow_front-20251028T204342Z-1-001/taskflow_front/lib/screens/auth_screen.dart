import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:taskflow_front/services/api_service.dart';
import 'package:taskflow_front/utils/auth_manager.dart';
import 'package:taskflow_front/models/utilisateur.dart'; // Import Utilisateur model
import 'package:taskflow_front/screens/task_list_screen.dart'; // Import TaskListScreen

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  _AuthScreenState createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // GlobalKey for the form to manage its state (validation, reset).
  final _formKey = GlobalKey<FormState>();

  // Controllers for text input fields.
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // State variable to toggle between login and signup forms.
  bool _isLogin = true;
  // State variable to show/hide a loading indicator during API calls.
  bool _isLoading = false;

  @override
  void dispose() {
    // Clean up the controllers when the widget is disposed to prevent memory leaks.
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Function to handle the form submission (login or signup).
  Future<void> _submitForm() async {
    // Validate all fields in the form.
    if (_formKey.currentState!.validate()) {
      // If the form is valid, proceed with the authentication attempt.

      // Show the loading indicator.
      setState(() {
        _isLoading = true;
      });

      try {
        // Get instances of ApiService and AuthManager.
        // Use listen: false as we are only calling methods.
        final apiService = ApiService();
        // AuthManager is only needed for *login* to save token
        // final authManager = Provider.of<AuthManager>(context, listen: false);


        if (_isLogin) {
          // Logic for user login.
          print('AuthScreen: Attempting login for email: ${_emailController.text}'); // Debug log
          final utilisateur = await apiService.connexion(
            _emailController.text,
            _passwordController.text,
          );
          print('AuthScreen: Login successful for user: ${utilisateur.nom}'); // Debug log

          // After a successful login, save the authentication data and navigate.
          if (utilisateur.id != null && utilisateur.nom != null && utilisateur.token != null) {
            // Get AuthManager here as it's only needed for login
            final authManager = Provider.of<AuthManager>(context, listen: false);
            await authManager.saveAuthData(utilisateur.token!, utilisateur.id!, utilisateur.nom!);
            print('AuthScreen: Auth data saved after login'); // Debug log

            // Navigate to TaskListScreen after successful login and data saving
            if (mounted) { // Check if the widget is still mounted before navigating
              print('AuthScreen: Navigating to TaskListScreen after successful login'); // Debug log
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const TaskListScreen()),
              );
            }
          } else {
            // If essential data is missing, throw an exception to be caught below.
            // This exception's message will be handled by the catch block below.
            throw Exception('Received incomplete user data from server after successful login.');
          }


        } else {
          // Logic for user registration (signup).
          print('AuthScreen: Attempting signup for email: ${_emailController.text}'); // Debug log
          // We don't need the returned Utilisateur object for signup success logic
          await apiService.inscription(
            _nameController.text,
            _emailController.text,
            _passwordController.text,
          );
          print('AuthScreen: Signup successful'); // Debug log

          // Show success message and switch to login form after successful signup
          if (mounted) { // Check if mounted before showing SnackBar and changing state
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Inscription réussie ! Vous pouvez maintenant vous connecter.'),
                backgroundColor: Colors.green, // Use green for success
                behavior: SnackBarBehavior.floating,
                margin: EdgeInsets.all(20),
                duration: Duration(seconds: 4),
              ),
            );

            // Switch to login form and clear/reset fields
            setState(() {
              _isLogin = true; // Switch to login mode
              _nameController.clear(); // Clear name field (only used for signup)
              // Optionally keep email, but clearing ensures a fresh start
              _emailController.clear();
              _passwordController.clear(); // Always clear password after signup
              _formKey.currentState?.reset(); // Reset form validation
            });
            // DO NOT save token or navigate to TaskListScreen here after signup
          }
        }


      } catch (e) {
        // Catch any exceptions thrown during the API call or data processing.
        print('AuthScreen: API Error during auth: $e'); // Debug log the actual error

        // --- MODIFICATION START ---
        String errorMessage = e.toString();
        // Attempt to remove "Exception: " from the beginning if present
        // This handles standard Dart Exceptions thrown by APIService or other parts
        if (errorMessage.startsWith('Exception: ')) {
          errorMessage = errorMessage.substring('Exception: '.length);
        } else if (errorMessage.startsWith('Error: ')) {
          // Also check for "Error: " which is another common pattern
          errorMessage = errorMessage.substring('Error: '.length);
        }
        // If the error comes from a network request with a specific backend message
        // your ApiService might need to throw a custom exception that holds
        // the backend response body/message directly for more robust handling.
        // However, this stripping logic works for basic Exception messages.
        // --- MODIFICATION END ---


        // Display the cleaned error message to the user using a SnackBar.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $errorMessage'), // Display the cleaned error message
            backgroundColor: Colors.redAccent, // Use red for error indication
            behavior: SnackBarBehavior.floating, // Make it float for better visibility
            margin: const EdgeInsets.all(20), // Add some margin
            duration: const Duration(seconds: 4), // Show for 4 seconds
          ),
        );
      } finally {
        // Always hide the loading indicator, regardless of success or failure.
        // Check if the widget is still mounted before calling setState to avoid errors
        // if the widget is disposed during the async operation.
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
    // Build the UI for the authentication screen.
    return Scaffold(
      appBar: AppBar(
        title: Text(_isLogin ? 'Connexion' : 'Inscription'),
        // automaticallyImplyLeading: false, // Optional: Hide the back button on the initial auth screen
      ),
      body: Center( // Centrer le contenu verticalement et horizontalement
        child: SingleChildScrollView( // Allows the content to scroll if it overflows the screen
          padding: const EdgeInsets.all(24.0),
          child: Card( // Use a Card widget for a visually appealing container
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16), // Rounded corners for the card
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey, // Associate the form key
                child: Column(
                  mainAxisSize: MainAxisSize.min, // Make the column take minimum space needed
                  crossAxisAlignment: CrossAxisAlignment.stretch, // Stretch children horizontally
                  children: <Widget>[
                    // Title text based on whether it's login or signup.
                    Text(
                      _isLogin ? 'Bienvenue sur TaskFlow !' : 'Rejoignez TaskFlow !',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                    const SizedBox(height: 24), // Vertical spacing

                    // Name input field (only shown for signup).
                    if (!_isLogin)
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nom',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez entrer votre nom';
                          }
                          return null;
                        },
                      ),
                    if (!_isLogin) const SizedBox(height: 16), // Spacing after name field

                    // Email input field.
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      keyboardType: TextInputType.emailAddress, // Use email keyboard
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer votre email';
                        }
                        // Simple email format validation using a regular expression.
                        if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) {
                          return 'Veuillez entrer un email valide';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16), // Vertical spacing

                    // Password input field.
                    TextFormField(
                      controller: _passwordController,
                      decoration: const InputDecoration(
                        labelText: 'Mot de passe',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      obscureText: true, // Hide the password text
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer votre mot de passe';
                        }
                        // Simple password length validation.
                        if (value.length < 6) {
                          return 'Le mot de passe doit contenir au moins 6 caractères';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24), // Vertical spacing

                    // Submit button (shows loading indicator when _isLoading is true).
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                      onPressed: _submitForm, // Call _submitForm on press
                      child: Text(_isLogin ? 'Se connecter' : 'S\'inscrire'),
                    ),
                    const SizedBox(height: 16), // Vertical spacing

                    // Button to toggle between login and signup forms.
                    TextButton(
                      onPressed: () {
                        // Toggle the _isLogin state and update the UI.
                        setState(() {
                          _isLogin = !_isLogin;
                          // Clear and reset form fields when switching modes.
                          _nameController.clear();
                          _emailController.clear();
                          _passwordController.clear();
                          _formKey.currentState?.reset(); // Reset form validation state
                        });
                      },
                      child: Text(
                        _isLogin
                            ? 'Pas encore de compte ? S\'inscrire'
                            : 'Déjà un compte ? Se connecter',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
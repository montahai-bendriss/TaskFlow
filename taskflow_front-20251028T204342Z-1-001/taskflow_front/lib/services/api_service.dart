import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:taskflow_front/models/utilisateur.dart';
import 'package:taskflow_front/models/tache.dart';

// Replace with the actual URL of your backend API.
// If running on a physical device, use your machine's local IP address instead of localhost.
// For web, 'localhost' usually works if the backend is also on localhost.
const String baseUrl = 'http://localhost:5000/api'; // Ensure the port matches your backend

class ApiService {
  // Helper method for making HTTP requests and handling common responses/errors.
  Future<http.Response> _sendRequest(
      String method,
      String endpoint, {
        Map<String, String>? headers,
        Object? body,
        String? token,
      }) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final Map<String, String> requestHeaders = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token', // Add token if provided
      ...?headers, // Add any additional headers
    };

    print('ApiService: Sending $method request to $uri'); // Log request details
    if (body != null) {
      print('ApiService: Request body: ${jsonEncode(body)}'); // Log request body
    }


    http.Response response;
    switch (method.toUpperCase()) {
      case 'GET':
        response = await http.get(uri, headers: requestHeaders);
        break;
      case 'POST':
        response = await http.post(uri, headers: requestHeaders, body: jsonEncode(body));
        break;
      case 'PUT':
        response = await http.put(uri, headers: requestHeaders, body: jsonEncode(body));
        break;
      case 'DELETE':
        response = await http.delete(uri, headers: requestHeaders);
        break;
      default:
        throw UnsupportedError('Unsupported HTTP method: $method');
    }

    print('ApiService: Received response for $endpoint with status code: ${response.statusCode}'); // Log response status
    print('ApiService: Response body: ${response.body}'); // Log response body

    // Basic error handling based on status codes
    if (response.statusCode >= 400) {
      String errorMessage = 'An error occurred';
      try {
        final errorJson = jsonDecode(response.body);
        errorMessage = errorJson['message'] ?? errorMessage; // Use backend message if available
      } catch (e) {
        print('ApiService: Error decoding error response body: $e'); // Log error during error decoding
        // Fallback to a generic message if error body is not readable JSON
        errorMessage = 'Server error (Code: ${response.statusCode}). Could not read error message.';
      }
      throw Exception(errorMessage);
    }

    return response;
  }

  // Method for user registration (inscription).
  Future<Utilisateur> inscription(String nom, String email, String motDePasse) async {
    final response = await _sendRequest(
      'POST',
      '/utilisateurs/inscription',
      body: {'nom': nom, 'email': email, 'motdepasse': motDePasse},
    );

    // If status code is 201 (handled by _sendRequest), parse the response body.
    try {
      final jsonResponse = jsonDecode(response.body);
      print('ApiService: inscription - JSON decoded successfully'); // Log
      final utilisateur = Utilisateur.fromJson(jsonResponse);
      print('ApiService: inscription - Utilisateur.fromJson completed'); // Log
      // We still check for nulls here as a safeguard, even though the model fields are nullable.
      // If essential data is missing, it's a backend issue, but we handle it gracefully.
      if (utilisateur.id == null || utilisateur.nom == null || utilisateur.email == null || utilisateur.token == null) {
        print('ApiService: inscription - WARNING: Parsed Utilisateur has null essential fields!'); // Warning Log
        // You might throw a specific exception here if these fields are strictly required client-side.
        // For now, we proceed but log a warning.
      }
      return utilisateur;
    } catch (e) {
      print('ApiService: inscription - Error parsing success response: $e'); // Log parsing error
      throw Exception('Erreur de traitement de la réponse d\'inscription: ${e.toString()}');
    }
  }

  // Method for user login (connexion).
  Future<Utilisateur> connexion(String email, String motDePasse) async {
    final response = await _sendRequest(
      'POST',
      '/utilisateurs/connexion',
      body: {'email': email, 'motdepasse': motDePasse},
    );

    // If status code is 200 (handled by _sendRequest), parse the response body.
    try {
      final jsonResponse = jsonDecode(response.body);
      print('ApiService: connexion - JSON decoded successfully'); // Log
      final utilisateur = Utilisateur.fromJson(jsonResponse);
      print('ApiService: connexion - Utilisateur.fromJson completed'); // Log
      // Check for nulls as a safeguard
      if (utilisateur.id == null || utilisateur.nom == null || utilisateur.email == null || utilisateur.token == null) {
        print('ApiService: connexion - WARNING: Parsed Utilisateur has null essential fields!'); // Warning Log
        // You might throw a specific exception here if these fields are strictly required client-side.
        // For now, we proceed but log a warning.
      }
      return utilisateur;
    } catch (e) {
      print('ApiService: connexion - Error parsing success response: $e'); // Log parsing error
      throw Exception('Erreur de traitement de la réponse de connexion: ${e.toString()}');
    }
  }

  // Method to get tasks for the authenticated user.
  Future<List<Tache>> getTaches(String token) async {
    final response = await _sendRequest(
      'GET',
      '/taches',
      token: token, // Pass the authentication token
    );

    // If status code is 200 (handled by _sendRequest), parse the response body (list of tasks).
    try {
      List jsonResponse = jsonDecode(response.body);
      print('ApiService: getTaches - JSON decoded successfully'); // Log
      final taches = jsonResponse.map((tacheJson) => Tache.fromJson(tacheJson)).toList();
      print('ApiService: getTaches - Tache.fromJson completed for all tasks'); // Log
      return taches;
    } catch (e) {
      print('ApiService: getTaches - Error parsing success response: $e'); // Log parsing error
      throw Exception('Erreur de traitement de la réponse des tâches: ${e.toString()}');
    }
  }

  // Method to create a new task.
  Future<Tache> creerTache(String token, Tache tache) async {
    final response = await _sendRequest(
      'POST',
      '/taches',
      token: token, // Pass the authentication token
      body: tache.toJson(), // Convert Tache object to JSON
    );

    // If status code is 201 (handled by _sendRequest), parse the response body (the created task).
    try {
      final jsonResponse = jsonDecode(response.body);
      print('ApiService: creerTache - JSON decoded successfully'); // Log
      final createdTache = Tache.fromJson(jsonResponse);
      print('ApiService: creerTache - Tache.fromJson completed'); // Log
      return createdTache;
    } catch (e) {
      print('ApiService: creerTache - Error parsing success response: $e'); // Log parsing error
      throw Exception('Erreur de traitement de la réponse de création de tâche: ${e.toString()}');
    }
  }

  // Method to update an existing task.
  Future<Tache> updateTache(String token, String tacheId, Tache tache) async {
    final response = await _sendRequest(
      'PUT',
      '/taches/$tacheId',
      token: token, // Pass the authentication token
      body: tache.toJson(), // Convert Tache object to JSON
    );

    // If status code is 200 (handled by _sendRequest), parse the response body (the updated task).
    try {
      final jsonResponse = jsonDecode(response.body);
      print('ApiService: updateTache - JSON decoded successfully'); // Log
      final updatedTache = Tache.fromJson(jsonResponse);
      print('ApiService: updateTache - Tache.fromJson completed'); // Log
      return updatedTache;
    } catch (e) {
      print('ApiService: updateTache - Error parsing success response: $e'); // Log parsing error
      throw Exception('Erreur de traitement de la réponse de mise à jour de tâche: ${e.toString()}');
    }
  }

  // Method to delete a task.
  Future<void> supprimerTache(String token, String tacheId) async {
    // _sendRequest handles the status code check (expects 200 for success).
    await _sendRequest(
      'DELETE',
      '/taches/$tacheId',
      token: token, // Pass the authentication token
    );
    print('ApiService: supprimerTache - Task deleted successfully'); // Log
    // No response body to parse on successful deletion (assuming backend returns 200 with empty body or a simple message)
  }
}

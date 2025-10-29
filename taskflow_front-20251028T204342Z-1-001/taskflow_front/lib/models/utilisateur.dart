// Dart model for the User.
class Utilisateur {
  // Made these fields nullable (String?) to gracefully handle cases where the backend
  // might return null for these fields in the JSON response, as observed in logs.
  final String? id;
  final String? nom;
  final String? email;
  final String? token; // The authentication token, which is nullable (only present after login/signup)

  // Constructor for creating a Utilisateur instance.
  Utilisateur({
    required this.id, // Still marked as required in constructor for clarity, but the value can be null
    required this.nom, // Still marked as required in constructor for clarity, but the value can be null
    required this.email, // Still marked as required in constructor for clarity, but the value can be null
    this.token,
  });

  // Factory method to create a Utilisateur object from a JSON map.
  factory Utilisateur.fromJson(Map<String, dynamic> json) {
    // Safely access JSON values and cast them to nullable Strings.
    return Utilisateur(
      id: json['_id'] as String?,
      nom: json['nom'] as String?,
      email: json['email'] as String?,
      token: json['token'] as String?, // Already nullable
    );
  }

  // Method to convert a Utilisateur object to a JSON map.
  // Useful for sending user data to the backend (e.g., for updates, though not implemented here).
  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'nom': nom,
      'email': email,
      'token': token,
    };
  }
}

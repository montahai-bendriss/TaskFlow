// Dart model for the Task.
class Tache {
  final String id; // Unique ID of the task
  final String utilisateur; // ID of the user who owns the task
  String titre; // Title of the task
  String? description; // Optional description of the task
  DateTime? dateLimite; // Optional deadline for the task
  String priorite; // Priority level ('basse', 'moyenne', 'haute')
  String? categorie; // Optional category for the task
  bool terminee; // Completion status of the task

  // Timestamps managed by the backend
  final DateTime createdAt;
  final DateTime updatedAt;

  // Constructor for creating a Tache instance.
  Tache({
    required this.id,
    required this.utilisateur,
    required this.titre,
    this.description,
    this.dateLimite,
    required this.priorite,
    this.categorie,
    required this.terminee,
    required this.createdAt,
    required this.updatedAt,
  });

  // Factory method to create a Tache object from a JSON map.
  factory Tache.fromJson(Map<String, dynamic> json) {
    return Tache(
      id: json['_id'] as String,
      utilisateur: json['utilisateur'] as String,
      titre: json['titre'] as String,
      description: json['description'] as String?, // Nullable
      dateLimite: json['dateLimite'] != null ? DateTime.parse(json['dateLimite'] as String) : null, // Parse date string to DateTime, handle null
      priorite: json['priorite'] as String,
      categorie: json['categorie'] as String?, // Nullable
      terminee: json['terminee'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String), // Parse date string
      updatedAt: DateTime.parse(json['updatedAt'] as String), // Parse date string
    );
  }

  // Method to convert a Tache object to a JSON map.
  // Used when sending task data to the backend (create or update).
  Map<String, dynamic> toJson() {
    return {
      // Include ID for updates, backend might ignore for creation
      '_id': id,
      // User ID is typically set by the backend based on the authenticated user
      // 'utilisateur': utilisateur, // Usually not sent from frontend on create/update
      'titre': titre,
      'description': description,
      'dateLimite': dateLimite?.toIso8601String(), // Convert DateTime to ISO 8601 String, handle null
      'priorite': priorite,
      'categorie': categorie,
      'terminee': terminee,
      // createdAt and updatedAt are typically managed by the backend
      // 'createdAt': createdAt.toIso8601String(),
      // 'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

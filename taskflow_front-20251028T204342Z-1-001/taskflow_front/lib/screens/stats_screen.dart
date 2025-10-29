import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:taskflow_front/models/tache.dart';
import 'package:taskflow_front/services/api_service.dart';
import 'package:taskflow_front/utils/auth_manager.dart';
import 'package:taskflow_front/screens/auth_screen.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  _StatsScreenState createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  List<Tache> _tasks = [];
  int _totalTasks = 0;
  int _completedTasks = 0;
  int _pendingTasks = 0;
  Map<String, int> _tasksByCategory = {};
  Map<String, int> _tasksByPriority = {};
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _tasks = [];
      _totalTasks = 0;
      _completedTasks = 0;
      _pendingTasks = 0;
      _tasksByCategory = {};
      _tasksByPriority = {};
    });

    try {
      final authManager = Provider.of<AuthManager>(context, listen: false);
      final apiService = ApiService();

      if (authManager.token != null) {
        final fetchedTasks = await apiService.getTaches(authManager.token!);
        _tasks = fetchedTasks;
        _calculateStats();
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
      }
    } catch (e) {
      String errorMessage = e.toString();
      if (errorMessage.startsWith('Exception: ')) {
        errorMessage = errorMessage.substring('Exception: '.length);
      } else if (errorMessage.startsWith('Error: ')) {
        errorMessage = errorMessage.substring('Error: '.length);
      }
      _errorMessage = 'Erreur lors du chargement des statistiques: $errorMessage';
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _calculateStats() {
    _totalTasks = _tasks.length;
    _completedTasks = _tasks.where((tache) => tache.terminee).length;
    _pendingTasks = _totalTasks - _completedTasks;
    _tasksByCategory = {};
    _tasksByPriority = {};

    for (final tache in _tasks) {
      final category = tache.categorie != null && tache.categorie!.isNotEmpty ? tache.categorie! : 'Non catégorisé';
      _tasksByCategory[category] = (_tasksByCategory[category] ?? 0) + 1;

      final priority = tache.priorite;
      _tasksByPriority[priority] = (_tasksByPriority[priority] ?? 0) + 1;
    }

    _tasksByCategory = Map.fromEntries(_tasksByCategory.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
    _tasksByPriority = Map.fromEntries(_tasksByPriority.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
  }

  List<PieChartSectionData> _getTaskStatusPieChartSections() {
    if (_totalTasks == 0) return [];

    const double radius = 50;

    return [
      PieChartSectionData(
        color: Colors.green,
        value: _completedTasks.toDouble(),
        title: '${_completedTasks} (${(_completedTasks / _totalTasks * 100).toStringAsFixed(1)}%)',
        radius: radius,
        titleStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          shadows: [Shadow(color: Colors.black, blurRadius: 2)],
        ),
        badgeWidget: Icon(Icons.check_circle, color: Colors.white, size: 20),
        badgePositionPercentageOffset: 1.2,
      ),
      PieChartSectionData(
        color: Theme.of(context).primaryColor,
        value: _pendingTasks.toDouble(),
        title: '${_pendingTasks} (${(_pendingTasks / _totalTasks * 100).toStringAsFixed(1)}%)',
        radius: radius,
        titleStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          shadows: [Shadow(color: Colors.black, blurRadius: 2)],
        ),
        badgeWidget: Icon(Icons.timer, color: Colors.white, size: 20),
        badgePositionPercentageOffset: 1.2,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistiques des Tâches')),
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
              const Text('Erreur de chargement:', style: TextStyle(color: Colors.redAccent, fontSize: 18)),
              const SizedBox(height: 8),
              Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent, fontSize: 14)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _loadTasks, child: const Text('Réessayer')),
            ],
          ),
        ),
      )
          : _totalTasks == 0
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.info_outline, size: 60, color: Colors.grey),
              const SizedBox(height: 10),
              const Text('Aucune tâche pour afficher des statistiques.', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, color: Colors.grey)),
              const SizedBox(height: 8),
              Text('Créez des tâches depuis l\'écran "Mes Tâches" !', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
            ],
          ),
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Résumé des Tâches', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Text('Total Tâches: $_totalTasks', style: const TextStyle(fontSize: 16)),
                    const SizedBox(height: 4),
                    Text('Tâches Complétées: $_completedTasks', style: const TextStyle(fontSize: 16, color: Colors.green)),
                    const SizedBox(height: 4),
                    Text('Tâches en Attente: $_pendingTasks', style: TextStyle(fontSize: 16, color: Theme.of(context).primaryColor)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Statut des Tâches', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 24),
                    AspectRatio(
                      aspectRatio: 1.3,
                      child: PieChart(
                        PieChartData(
                          sections: _getTaskStatusPieChartSections(),
                          borderData: FlBorderData(show: false),
                          sectionsSpace: 4,
                          centerSpaceRadius: 40,
                          pieTouchData: PieTouchData(
                            touchCallback: (event, pieTouchResponse) {},
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildLegendItem(color: Colors.green, text: 'Complétées'),
                        const SizedBox(width: 20),
                        _buildLegendItem(color: Theme.of(context).primaryColor, text: 'En Attente'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_tasksByCategory.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tâches par Catégorie', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _tasksByCategory.entries
                            .map((entry) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Text('${entry.key}: ${entry.value}'),
                        ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),
            if (_tasksByPriority.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tâches par Priorité', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _tasksByPriority.entries
                            .map((entry) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Text('${entry.key.capitalize()}: ${entry.value}'),
                        ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem({required Color color, required String text}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 14)),
      ],
    );
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}

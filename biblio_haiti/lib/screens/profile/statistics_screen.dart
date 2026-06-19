import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';

final statsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) {
    return {
      'booksRead': 0,
      'quizzesCompleted': 0,
      'totalStars': 0,
      'streak': 0,
      'weeklyActivity': List.filled(7, 0),
      'totalPagesRead': 0,
    };
  }

  return {
    'booksRead': user.booksCompleted,
    'quizzesCompleted': user.quizzesTaken,
    'totalStars': user.stars,
    'streak': user.currentStreak,
    'weeklyActivity': List.filled(7, 0),
    'totalPagesRead': user.totalPagesRead,
  };
});

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(statsProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: const Text('Statistiques'),
        centerTitle: true,
      ),
      body: statsAsync.when(
        data: (stats) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildStatsGrid(context, stats),
            const SizedBox(height: 24),
            _buildWeeklyChart(context, stats),
            const SizedBox(height: 24),
            _buildReadingInfo(context, stats),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
        error: (_, __) => const Center(child: Text('Erreur de chargement')),
      ),
    );
  }

  Widget _buildStatsGrid(BuildContext context, Map<String, dynamic> stats) {
    final items = [
      {'label': 'Livres lus', 'value': '${stats['booksRead']}', 'icon': Icons.menu_book, 'color': AppColors.info},
      {'label': 'Quiz joués', 'value': '${stats['quizzesCompleted']}', 'icon': Icons.quiz, 'color': AppColors.success},
      {'label': 'Étoiles', 'value': '${stats['totalStars']}', 'icon': Icons.star, 'color': AppColors.gold},
      {'label': 'Jours consécutifs', 'value': '${stats['streak']}', 'icon': Icons.local_fire_department, 'color': AppColors.crimson},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.5,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final stat = items[index];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(stat['icon'] as IconData, color: stat['color'] as Color, size: 24),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stat['value'] as String,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(stat['label'] as String, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWeeklyChart(BuildContext context, Map<String, dynamic> stats) {
    final weekly = (stats['weeklyActivity'] as List).cast<int>();
    final maxY = weekly.reduce((a, b) => a > b ? a : b).toDouble();
    final chartMax = maxY > 0 ? maxY + 10 : 100.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Activité (7 derniers jours)', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: weekly.every((v) => v == 0)
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bar_chart, size: 48, color: AppColors.textSecondary.withOpacity(0.3)),
                        const SizedBox(height: 8),
                        Text('Pas encore d\'activité', style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  )
                : BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: chartMax,
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(days[value.toInt()], style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                              );
                            },
                          ),
                        ),
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(7, (i) => _buildBarGroup(i, weekly[i].toDouble())),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _buildBarGroup(int x, double y) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: AppColors.gold,
          width: 20,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
      ],
    );
  }

  Widget _buildReadingInfo(BuildContext context, Map<String, dynamic> stats) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Résumé', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          _buildInfoRow(context, Icons.menu_book, 'Livres terminés', '${stats['booksRead']}'),
          const SizedBox(height: 12),
          _buildInfoRow(context, Icons.description, 'Pages lues', '${stats['totalPagesRead']}'),
          const SizedBox(height: 12),
          _buildInfoRow(context, Icons.quiz, 'Quiz complétés', '${stats['quizzesCompleted']}'),
          const SizedBox(height: 12),
          _buildInfoRow(context, Icons.star, 'Étoiles totales', '${stats['totalStars']}'),
          const SizedBox(height: 12),
          _buildInfoRow(context, Icons.local_fire_department, 'Série actuelle', '${stats['streak']} jours'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.gold, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
        Text(value, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.gold)),
      ],
    );
  }
}

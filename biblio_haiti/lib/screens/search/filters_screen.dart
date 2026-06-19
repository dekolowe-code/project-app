import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';

class FiltersScreen extends StatefulWidget {
  const FiltersScreen({super.key});

  @override
  State<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends State<FiltersScreen> {
  String _selectedCategory = 'Tous';
  String _selectedType = 'Tous';
  String _selectedPrice = 'Tous';
  String _selectedLanguage = 'Tous';
  String _selectedSort = 'Plus récent';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: const Text('Filtres'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildFilterSection(
            context,
            'Catégorie',
            ['Tous', ...AppConstants.categories.map((c) => c['name'] as String)],
            _selectedCategory,
            (value) => setState(() => _selectedCategory = value),
          ),
          const SizedBox(height: 24),
          _buildFilterSection(
            context,
            'Type de livre',
            ['Tous', 'PDF', 'Audio', 'Interactif'],
            _selectedType,
            (value) => setState(() => _selectedType = value),
          ),
          const SizedBox(height: 24),
          _buildFilterSection(
            context,
            'Prix',
            ['Tous', 'Gratuit', 'Premium'],
            _selectedPrice,
            (value) => setState(() => _selectedPrice = value),
          ),
          const SizedBox(height: 24),
          _buildFilterSection(
            context,
            'Langue',
            ['Tous', 'Français', 'Créole', 'Anglais'],
            _selectedLanguage,
            (value) => setState(() => _selectedLanguage = value),
          ),
          const SizedBox(height: 24),
          _buildFilterSection(
            context,
            'Trier par',
            ['Plus récent', 'Populaire', 'Note', 'Alphabétique'],
            _selectedSort,
            (value) => setState(() => _selectedSort = value),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.bgBase,
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _selectedCategory = 'Tous';
                      _selectedType = 'Tous';
                      _selectedPrice = 'Tous';
                      _selectedLanguage = 'Tous';
                      _selectedSort = 'Plus récent';
                    });
                  },
                  child: const Text('Réinitialiser'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
          onPressed: () => context.go('/search'),
                  child: const Text('Appliquer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSection(
    BuildContext context,
    String title,
    List<String> options,
    String selected,
    ValueChanged<String> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: options.map((option) {
            final isSelected = selected == option;
            return GestureDetector(
              onTap: () => onChanged(option),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.gold : AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  option,
                  style: TextStyle(
                    color: isSelected ? AppColors.bgBase : AppColors.textSecondary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

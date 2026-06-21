# BIBLIO-HAÏTI

Bibliothèque numérique haïtienne - Lire, Apprendre, Gagner, Partager

## Description

BIBLIO-HAÏTI est une application mobile Flutter qui permet aux utilisateurs de lire des livres numériques, de tester leurs connaissances via des quiz, et de gagner des étoiles (stars) comme récompense. L'application intègre un système de gamification complet avec des défis quotidiens, un classement, des badges, et une boutique.

## Fonctionnalités

### 20 Écrans complets

1. **Splash Screen** - Animation d'introduction avec le logo
2. **Onboarding** - 4 pages de présentation avec illustrations
3. **Login/Register** - Authentification par email et Google
4. **Accueil (Home)** - Dashboard avec recommandations, catégories, défi du jour
5. **Catégories** - Liste des catégories de livres
6. **Détail Livre** - Informations détaillées avec parallax 3D
7. **Lecture (Reader)** - Lecteur immersif avec mode nuit
8. **Bibliothèque** - Gestion des livres (tous, en cours, terminés, favoris)
9. **Quiz (Catégories)** - Choix de la difficulté
10. **Quiz (Questions)** - Questions à choix multiples avec timer
11. **Résultat Quiz** - Score avec animation confetti
12. **Gagner des Stars** - Tâches quotidiennes
13. **Boutique** - Achat de packs d'étoiles
14. **Regarder Ads** - Gagner des étoiles via publicités
15. **Classement** - Leaderboard avec podium
16. **Profil** - Informations utilisateur et menu
17. **Badges** - Système de récompenses visuelles
18. **Statistiques** - Graphiques d'activité (fl_chart)
19. **Recherche** - Recherche de livres avec filtres
20. **Paramètres** - Configuration de l'application

### Gamification

- **Système d'étoiles** : Gagnez des étoiles en lisant, répondant aux quiz, complétant des défis
- **Quiz** : 4 niveaux de difficulté (Facile, Moyen, Difficile, Spécial)
- **Badges** : Collectionnez des badges en atteignant des objectifs
- **Classement** : Compétition avec les autres utilisateurs
- **Défis quotidiens** : Tâches quotidiennes pour gagner des récompenses

## Stack Technique

- **Flutter** 3.x
- **Dart**
- **Supabase** (Backend, Auth, Database, Realtime)
- **Riverpod** (State Management)
- **GoRouter** (Navigation)
- **Google Fonts** (Typographie)
- **FL Chart** (Graphiques)
- **Confetti** (Animations)

## Configuration

### 1. Prérequis

- Flutter SDK >= 3.0.0
- Compte Supabase

### 2. Installation

```bash
# Cloner le projet
git clone <repository-url>
cd biblio_haiti

# Installer les dépendances
flutter pub get
```

### 3. Configuration Supabase

1. Créez un projet sur [Supabase](https://supabase.com)
2. Copiez l'URL et la clé anonyme
3. Remplacez dans `lib/main.dart` :

```dart
await Supabase.initialize(
  url: 'VOTRE_SUPABASE_URL',
  anonKey: 'VOTRE_SUPABASE_ANON_KEY',
);
```

### 4. Base de données

Exécutez le script SQL dans l'éditeur SQL de Supabase :

```sql
-- Voir le fichier supabase_schema.sql
```

### 5. Lancer l'application

```bash
flutter run
```

## Structure du projet

```
lib/
├── core/
│   ├── constants.dart      # Constantes et configurations
│   ├── router.dart         # Configuration GoRouter
│   └── theme.dart          # Thème et design tokens
├── models/
│   ├── book_model.dart     # Modèle Livre
│   ├── user_model.dart     # Modèle Utilisateur
│   └── quiz_model.dart     # Modèles Quiz
├── providers/
│   ├── auth_provider.dart  # Authentification
│   ├── book_provider.dart  # Gestion des livres
│   ├── quiz_provider.dart  # Gestion des quiz
│   └── stars_provider.dart # Gestion des étoiles
├── screens/
│   ├── splash/
│   ├── onboarding/
│   ├── auth/
│   ├── home/
│   ├── books/
│   ├── reader/
│   ├── library/
│   ├── quiz/
│   ├── stars/
│   ├── social/
│   ├── profile/
│   ├── search/
│   └── settings/
├── widgets/
│   ├── bottom_nav_bar.dart
│   └── star_counter.dart
└── main.dart
```

## Schéma de la base de données Supabase

### Tables principales

- **profiles** : Profils utilisateurs
- **books** : Livres disponibles
- **user_books** : Progression de lecture
- **quiz_questions** : Questions de quiz
- **quiz_results** : Résultats des quiz
- **daily_tasks** : Tâches quotidiennes
- **badges** : Badges disponibles
- **user_badges** : Badges débloqués
- **leaderboard_readers** : Classement lecteurs
- **reading_activity** : Activité de lecture

### Fonctions RPC

- **increment_stars** : Incrémenter les étoiles
- **get_total_pages_read** : Total des pages lues

## Personnalisation

### Couleurs

Modifiez les couleurs dans `lib/core/theme.dart` :

```dart
static const Color bgBase = Color(0xFF0A1628);
static const Color gold = Color(0xFFF59E0B);
static const Color crimson = Color(0xFFDC2626);
```

### Catégories

Ajoutez des catégories dans `lib/core/constants.dart` :

```dart
static const List<Map<String, dynamic>> categories = [
  {'id': 'education', 'name': 'Éducation', 'icon': 'school', 'color': 0xFF10B981},
  // ...
];
```

Pour les futures mises à jour
- Incrémente version dans pubspec.yaml (ex: 1.0.0+1 → 1.1.0+2)
- Relance flutter build apk --release --split-per-abi
- Upload le nouvel APK sur le dashboard Uptodown

## Licence

MIT License - BIBLIO-HAÏTI



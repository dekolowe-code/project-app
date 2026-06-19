import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';

class WatchAdScreen extends ConsumerStatefulWidget {
  const WatchAdScreen({super.key});

  @override
  ConsumerState<WatchAdScreen> createState() => _WatchAdScreenState();
}

class _WatchAdScreenState extends ConsumerState<WatchAdScreen> {
  bool _isWatching = false;
  int _countdown = 15;
  bool _isCompleted = false;
  Timer? _timer;

  void _startAd() {
    HapticFeedback.mediumImpact();
    setState(() {
      _isWatching = true;
      _countdown = 15;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 0) {
        setState(() {
          _countdown--;
        });
      } else {
        _timer?.cancel();
        _completeAd();
      }
    });
  }

  void _completeAd() async {
    setState(() {
      _isWatching = false;
      _isCompleted = true;
    });

    await ref.read(currentUserProvider.notifier).addStars(15);

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.bgSurface,
          title: const Row(
            children: [
              Icon(Icons.star, color: AppColors.gold),
              SizedBox(width: 8),
              Text('Félicitations !'),
            ],
          ),
          content: const Text('Vous avez gagné 15 étoiles !'),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.go('/home');
              },
              child: const Text('Génial !'),
            ),
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
                  onPressed: () => context.go('/home'),
        ),
        title: const Text('Regarder une pub'),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.crimson.withOpacity(0.8),
                      AppColors.gold.withOpacity(0.6),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Icon(
                  Icons.play_circle_fill,
                  size: 60,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),
              if (!_isWatching && !_isCompleted) ...[
                Text(
                  'Regarder une publicité et gagnez des stars !',
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.bgSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star, color: AppColors.gold, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Récompense : +15 étoiles',
                        style: TextStyle(
                          color: AppColors.gold,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _startAd,
                    child: const Text('Regarder la pub'),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
          onPressed: () => context.go('/home'),
                  child: const Text('Plus tard'),
                ),
              ] else if (_isWatching) ...[
                Text(
                  'Publicité en cours...',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 80,
                  height: 80,
                  child: CircularProgressIndicator(
                    value: (15 - _countdown) / 15,
                    strokeWidth: 6,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                    backgroundColor: AppColors.bgSurface,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '$_countdown s',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: AppColors.gold,
                      ),
                ),
              ] else ...[
                const Icon(
                  Icons.check_circle,
                  color: AppColors.success,
                  size: 64,
                ),
                const SizedBox(height: 16),
                Text(
                  'Mission accomplie !',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

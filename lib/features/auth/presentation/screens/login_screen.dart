import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/auth_providers.dart';

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.isLoading;
    final error = authState.hasError ? authState.error.toString() : null;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.graphic_eq_rounded,
                size: 88,
                color: AppTheme.defaultAccent,
              ).animate().fadeIn(duration: 500.ms).scale(
                    begin: const Offset(0.8, 0.8),
                    end: const Offset(1, 1),
                    curve: Curves.easeOutBack,
                  ),
              const SizedBox(height: 24),
              Text(
                'Paadal',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 40),
              ).animate().fadeIn(delay: 150.ms, duration: 400.ms),
              const SizedBox(height: 12),
              Text(
                'Your music, remote-controlled from\nthe Spotify app you already have.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ).animate().fadeIn(delay: 250.ms, duration: 400.ms),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () => ref.read(authNotifierProvider.notifier).login(),
                  icon: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : const Icon(Icons.login_rounded),
                  label: Text(isLoading ? 'Connecting…' : 'Continue with Spotify'),
                ),
              ).animate().fadeIn(delay: 350.ms, duration: 400.ms).slideY(begin: 0.15, end: 0),
              if (error != null) ...[
                const SizedBox(height: 16),
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red.shade300, fontSize: 13),
                ).animate().shake(),
              ],
              const SizedBox(height: 24),
              Text(
                'Requires the official Spotify app and Premium\nfor playback control.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ).animate().fadeIn(delay: 450.ms, duration: 400.ms),
            ],
          ),
        ),
      ),
    );
  }
}

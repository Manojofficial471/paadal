import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/router/nav/nav_style_options.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../../player/presentation/providers/demo_playback_provider.dart';

/// Profile tab: who you're signed in as, app appearance settings, and
/// account actions. Replaces the old profile bottom sheet (which ran out
/// of room once the navigation-style options were added).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final accent = Theme.of(context).colorScheme.primary;
    // Content scrolls under the floating nav bar; this keeps the last
    // section reachable above it (see Scaffold.extendBody in AppShell).
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(userProfileProvider),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _Header(profileAsync: profileAsync, accent: accent),
            ),
            const SliverToBoxAdapter(child: _SectionLabel('Appearance')),
            const SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(child: _NavStyleSection()),
            ),
            if (DemoPlaybackController.available) ...[
              const SliverToBoxAdapter(child: _SectionLabel('Developer')),
              const SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(child: _DemoPlaybackTile()),
              ),
            ],
            const SliverToBoxAdapter(child: _SectionLabel('Account')),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: _LogoutButton(
                  onConfirmed: () =>
                      ref.read(authNotifierProvider.notifier).logout(),
                ),
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: bottomInset + 32)),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.profileAsync, required this.accent});

  final AsyncValue<UserProfile> profileAsync;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final profile = profileAsync.valueOrNull;
    final topInset = MediaQuery.paddingOf(context).top;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      padding: EdgeInsets.fromLTRB(24, topInset + 32, 24, 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accent.withValues(alpha: .32), Colors.transparent],
        ),
      ),
      child: Column(
        children: [
          // Avatar inside a glowing accent ring.
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: [accent, Color.lerp(accent, Colors.white, .5)!, accent],
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: .45),
                  blurRadius: 30,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 54,
              backgroundColor: AppTheme.surfaceVariant,
              backgroundImage: profile?.imageUrl != null
                  ? CachedNetworkImageProvider(profile!.imageUrl!)
                  : null,
              child: profile?.imageUrl == null
                  ? const Icon(Icons.person_rounded, size: 48)
                  : null,
            ),
          ).animate().scale(
            begin: const Offset(.85, .85),
            duration: 450.ms,
            curve: Curves.easeOutBack,
          ),
          const SizedBox(height: 18),
          if (profileAsync.isLoading && profile == null)
            const SizedBox(
              height: 60,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (profile == null)
            Text(
              "Couldn't load your profile.",
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else ...[
            Text(
              profile.displayName,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.displayLarge?.copyWith(fontSize: 28),
            ),
            if (profile.email != null) ...[
              const SizedBox(height: 4),
              Text(
                profile.email!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 12),
            _PlanChip(isPremium: profile.isPremium, accent: accent),
          ],
        ],
      ).animate().fadeIn(duration: 350.ms),
    );
  }
}

class _PlanChip extends StatelessWidget {
  const _PlanChip({required this.isPremium, required this.accent});

  final bool isPremium;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final color = isPremium ? accent : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPremium ? Icons.workspace_premium_rounded : Icons.person_rounded,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            isPremium ? 'Premium' : 'Free',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: .3,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
          color: Colors.white.withValues(alpha: .55),
        ),
      ),
    );
  }
}

class _NavStyleSection extends StatelessWidget {
  const _NavStyleSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
          child: Text(
            'Navigation style — pick one and watch the bar change.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const NavStyleOptions(),
      ],
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.onConfirmed});

  final VoidCallback onConfirmed;

  Future<void> _confirm(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Log out?'),
        content: const Text("You'll need to sign in with Spotify again."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Log out',
              style: TextStyle(color: Colors.red.shade300),
            ),
          ),
        ],
      ),
    );
    if (ok == true) onConfirmed();
  }

  @override
  Widget build(BuildContext context) {
    final red = Colors.red.shade300;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: red,
          side: BorderSide(color: red.withValues(alpha: .4)),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: const Icon(Icons.logout_rounded),
        label: const Text('Log out'),
        onPressed: () => _confirm(context),
      ),
    );
  }
}

/// Debug-only switch for simulated playback (test songs, no Spotify app).
class _DemoPlaybackTile extends ConsumerWidget {
  const _DemoPlaybackTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(demoPlaybackProvider);
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withValues(alpha: .04),
        border: Border.all(color: Colors.white.withValues(alpha: .06)),
      ),
      child: SwitchListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        secondary: Icon(
          Icons.science_rounded,
          color: enabled ? accent : Colors.white70,
        ),
        title: const Text(
          'Demo playback',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          DemoPlaybackController.isSimulator
              ? 'Test songs instead of the Spotify app (on by default in the simulator).'
              : 'Test songs instead of the Spotify app.',
        ),
        value: enabled,
        onChanged: (v) => ref.read(demoPlaybackProvider.notifier).set(v),
      ),
    );
  }
}

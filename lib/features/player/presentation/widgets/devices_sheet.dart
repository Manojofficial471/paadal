import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_placeholders.dart';
import '../providers/player_providers.dart';

Future<void> showDevicesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    // Over the whole app — inside a tab's navigator the floating nav bar
    // would be drawn on top of the sheet.
    useRootNavigator: true,
    backgroundColor: AppTheme.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => const _DevicesSheetContent(),
  );
}

IconData _iconFor(String type) {
  switch (type.toLowerCase()) {
    case 'smartphone':
      return Icons.smartphone_rounded;
    case 'computer':
      return Icons.computer_rounded;
    case 'speaker':
      return Icons.speaker_rounded;
    case 'tv':
      return Icons.tv_rounded;
    case 'tablet':
      return Icons.tablet_mac_rounded;
    default:
      return Icons.devices_other_rounded;
  }
}

class _DevicesSheetContent extends ConsumerWidget {
  const _DevicesSheetContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devicesAsync = ref.watch(devicesProvider);
    final accent = Theme.of(context).colorScheme.primary;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .25),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Connect to a device',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: devicesAsync.when(
                loading: () => const SizedBox(
                  height: 160,
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
                error: (error, stackTrace) => const SizedBox(
                  height: 160,
                  child: EmptyState(
                    message: "Couldn't load your devices right now.",
                  ),
                ),
                data: (devices) {
                  if (devices.isEmpty) {
                    return const SizedBox(
                      height: 160,
                      child: EmptyState(
                        icon: Icons.devices_other_rounded,
                        message:
                            'No devices found. Open Spotify on a device '
                            "to see it here.",
                      ),
                    );
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    itemCount: devices.length,
                    itemBuilder: (context, index) {
                      final device = devices[index];
                      return ListTile(
                        leading: Icon(
                          _iconFor(device.type),
                          color: device.isActive
                              ? accent
                              : Colors.white.withValues(alpha: .7),
                        ),
                        title: Text(
                          device.name,
                          style: TextStyle(
                            fontWeight: device.isActive
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        subtitle: device.volumePercent != null
                            ? Text('Volume ${device.volumePercent}%')
                            : null,
                        trailing: device.isActive
                            ? Icon(Icons.check_circle_rounded, color: accent)
                            : null,
                        onTap: device.id == null || device.isActive
                            ? null
                            : () async {
                                try {
                                  await ref
                                      .read(playerControllerProvider.notifier)
                                      .transferPlayback(device.id!);
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                } catch (_) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          "Couldn't switch devices.",
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                      );
                    },
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

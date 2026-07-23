import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/lyrics_panel.dart';

class LyricsScreen extends StatelessWidget {
  const LyricsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Lyrics'),
        backgroundColor: Colors.transparent,
      ),
      body: const LyricsPanel(),
    );
  }
}

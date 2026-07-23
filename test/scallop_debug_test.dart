// Throwaway visual debug harness — NOT a real test. Renders the exact same
// clip-path geometry used by _ScallopedBottomClipper in now_playing_screen.dart
// (copy-pasted here since it's private to that file) to a PNG so it can be
// visually inspected without needing a live device + Spotify session.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

class _ScallopedBottomClipper extends CustomClipper<Path> {
  const _ScallopedBottomClipper({
    required this.cornerRadius,
    required this.sideDipFraction,
    required this.sideDipHalfWidth,
    required this.sideDipDepth,
    required this.centerDipHalfWidth,
    required this.centerDipDepth,
  });

  final double cornerRadius;
  final double sideDipFraction;
  final double sideDipHalfWidth;
  final double sideDipDepth;
  final double centerDipHalfWidth;
  final double centerDipDepth;

  @override
  Path getClip(Size size) {
    final base = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(cornerRadius),
        ),
      );

    Rect notchRect(double cx, double halfWidth, double depth) =>
        Rect.fromCenter(
          center: Offset(cx, size.height),
          width: halfWidth * 2,
          height: depth * 2,
        );

    final notches = Path()
      ..addOval(
        notchRect(size.width * sideDipFraction, sideDipHalfWidth, sideDipDepth),
      )
      ..addOval(
        notchRect(
          size.width * (1 - sideDipFraction),
          sideDipHalfWidth,
          sideDipDepth,
        ),
      )
      ..addOval(
        notchRect(size.width / 2, centerDipHalfWidth, centerDipDepth),
      );

    return Path.combine(PathOperation.difference, base, notches);
  }

  @override
  bool shouldReclip(covariant _ScallopedBottomClipper oldClipper) => true;
}

const cardSize = 300.0;
const sideButtonSize = 38.0;
const playButtonSize = 92.0;
const sideNotchFraction = 0.18;
const overlapFraction = 0.28;
const notchPadding = 6.0;

const sideButtonBottom = sideButtonSize * (1 - overlapFraction);
const playButtonBottom = playButtonSize * (1 - overlapFraction);
const sideNotchDepth = sideButtonSize * overlapFraction + notchPadding;
const centerNotchDepth = playButtonSize * overlapFraction + notchPadding;

void main() {
  testWidgets('render scalloped card geometry to PNG', (tester) async {
    final clipper = _ScallopedBottomClipper(
      cornerRadius: 24,
      sideDipFraction: sideNotchFraction,
      sideDipHalfWidth: sideButtonSize / 2 + notchPadding,
      sideDipDepth: sideNotchDepth,
      centerDipHalfWidth: playButtonSize / 2 + notchPadding,
      centerDipDepth: centerNotchDepth,
    );

    final boundaryKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF2A1E3A),
          body: RepaintBoundary(
            key: boundaryKey,
            child: Padding(
              padding: const EdgeInsets.only(top: 40, left: 40),
              child: SizedBox(
                width: cardSize,
                height: cardSize + playButtonBottom + 20,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipPath(
                      clipper: clipper,
                      child: Container(
                        width: cardSize,
                        height: cardSize,
                        color: const Color(0xFFE8DCC8),
                        child: const Center(
                          child: Text(
                            'ART',
                            style:
                                TextStyle(fontSize: 40, color: Colors.black26),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -sideButtonBottom,
                      left: cardSize * sideNotchFraction - sideButtonSize / 2,
                      child: Container(
                        width: sideButtonSize,
                        height: sideButtonSize,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xE61A1A1A),
                        ),
                        child: const Icon(
                          Icons.skip_previous_rounded,
                          color: Colors.white,
                          size: sideButtonSize * 0.5,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -sideButtonBottom,
                      right: cardSize * sideNotchFraction - sideButtonSize / 2,
                      child: Container(
                        width: sideButtonSize,
                        height: sideButtonSize,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xE61A1A1A),
                        ),
                        child: const Icon(
                          Icons.skip_next_rounded,
                          color: Colors.white,
                          size: sideButtonSize * 0.5,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -playButtonBottom,
                      left: cardSize / 2 - playButtonSize / 2,
                      child: Container(
                        width: playButtonSize,
                        height: playButtonSize,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xE61A1A1A),
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: playButtonSize * 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final boundary = boundaryKey.currentContext!.findRenderObject()
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData!.buffer.asUint8List();

    final outFile = File(
      '/private/tmp/claude-501/-Users-mini-002-Desktop-Projects-paadal/8a8dcc38-9067-4390-8e6e-a6c97266db74/scratchpad/scallop_debug.png',
    );
    await outFile.parent.create(recursive: true);
    await outFile.writeAsBytes(bytes);
  });
}

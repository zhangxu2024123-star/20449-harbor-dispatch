import 'package:flutter/material.dart';

import '../theme.dart';

/// Shown instead of the board when deployment assembly fails.
///
/// A release that cannot assemble its profile, board bundle or routing table
/// should say so plainly rather than leaving the desk on a blank screen.
class BootFailureApp extends StatelessWidget {
  const BootFailureApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final String message = error.toString();
    return MaterialApp(
      title: 'Harbor Dispatch',
      debugShowCheckedModeBanner: false,
      theme: HarborTheme.light,
      home: Scaffold(
        key: const ValueKey<String>('boot_failure_screen'),
        backgroundColor: HarborColors.ink,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: HarborColors.sea,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.directions_boat_filled,
                        size: 19,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'HARBOR DISPATCH',
                      style: TextStyle(
                        color: HarborColors.tide,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.7,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 34),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: HarborColors.rustPale,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'BOOT STOPPED',
                    style: TextStyle(
                      color: HarborColors.rust,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'This release could not start',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 31,
                    fontWeight: FontWeight.w800,
                    height: 1.08,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Deployment assembly stopped before the dispatch board '
                  'loaded. Send this diagnostic to the harbor systems desk '
                  'before retrying with a new build.',
                  style: TextStyle(
                    color: Color(0xFFBBD0CC),
                    fontSize: 14.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF173F4B),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF2C5560)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'DIAGNOSTIC',
                        style: TextStyle(
                          color: HarborColors.tide,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        message,
                        key: const ValueKey<String>('boot_failure_message'),
                        style: const TextStyle(
                          color: Color(0xFFF1EDE2),
                          fontFamily: 'monospace',
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'The board is never shown from an unverified assembly.',
                  style: TextStyle(
                    color: Color(0xFF7FA09B),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

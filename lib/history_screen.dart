import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_state.dart';

enum TransferDirection { sent, received }

enum TransferStatus { sent, saved, open }

class HistoryEntry {
  final String title;
  final String details; // e.g. "14.2 MB · 9:38"
  final TransferDirection direction;
  final TransferStatus status;
  const HistoryEntry(this.title, this.details, this.direction, this.status);
}

class HistorySection {
  final String label;
  final List<HistoryEntry> entries;
  const HistorySection(this.label, this.entries);
}

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  // Mock data. Replace with your real transfer log.
  static const _sections = <HistorySection>[
    HistorySection('Today', [
      HistoryEntry('3 files to Calm Olive', '14.2 MB · 9:38',
          TransferDirection.sent, TransferStatus.sent),
      HistoryEntry('notes.zip from Brave Plum', '32 MB · 9:12',
          TransferDirection.received, TransferStatus.saved),
    ]),
    HistorySection('Yesterday', [
      HistoryEntry('video.mp4 from Quiet Fig', '210 MB · 18:03',
          TransferDirection.received, TransferStatus.open),
      HistoryEntry('2 photos to Swift Pear', '8.4 MB · 15:47',
          TransferDirection.sent, TransferStatus.sent),
      HistoryEntry('report.pdf from Calm Olive', '2.1 MB · 11:20',
          TransferDirection.received, TransferStatus.saved),
    ]),
    HistorySection('Earlier this week', [
      HistoryEntry('Holiday folder to Brave Plum', '1.2 GB · Mon 20:15',
          TransferDirection.sent, TransferStatus.sent),
      HistoryEntry('budget.xlsx from Quiet Fig', '1.3 MB · Mon 09:02',
          TransferDirection.received, TransferStatus.open),
      HistoryEntry('IMG_2041.jpg to Swift Pear', '4.6 MB · Sun 17:30',
          TransferDirection.sent, TransferStatus.sent),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Text(
                'History',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  for (final section in _sections) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        section.label,
                        style: TextStyle(
                          fontSize: 18,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    for (final entry in section.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _HistoryCard(entry: entry),
                      ),
                    const SizedBox(height: 4),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final HistoryEntry entry;
  const _HistoryCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final isSent = entry.direction == TransferDirection.sent;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.ringInner,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              isSent
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              color: AppColors.accent,
              size: 30,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: TextStyle(
                    fontSize: 22,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.details,
                  style: TextStyle(
                    fontSize: 17,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _StatusPill(status: entry.status),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final TransferStatus status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color background;
    final Color foreground;

    switch (status) {
      case TransferStatus.sent:
        label = 'Sent';
        background = AppColors.pill;
        foreground = AppColors.accent;
      case TransferStatus.saved:
        label = 'Saved';
        background = AppColors.pill;
        foreground = AppColors.accent;
      case TransferStatus.open:
        label = 'Open';
        background = AppColors.pillMuted;
        foreground = AppColors.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: foreground,
        ),
      ),
    );
  }
}
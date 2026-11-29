import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_state.dart';

enum TransferDirection { sent, received }

enum TransferStatus { sent, saved, open }

class HistoryEntry {
  final String title;
  final double totalMb;
  final DateTime timestamp;
  final TransferDirection direction;
  final TransferStatus status;

  const HistoryEntry({
    required this.title,
    required this.totalMb,
    required this.timestamp,
    required this.direction,
    required this.status,
  });

  String get details {
    final sizeText = totalMb < 0.01
        ? '${(totalMb * 1024).toStringAsFixed(1)} KB'
        : totalMb >= 1024
        ? '${(totalMb / 1024).toStringAsFixed(1)} GB'
        : '${totalMb.toStringAsFixed(1)} MB';

    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final entryDay = DateTime(timestamp.year, timestamp.month, timestamp.day);
    final diffDays = today.difference(entryDay).inDays;

    if (diffDays <= 1) {
      return '$sizeText · $hh:$mm';
    }
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayLabel = weekdays[timestamp.weekday - 1];
    return '$sizeText · $dayLabel $hh:$mm';
  }
}

class HistorySection {
  final String label;
  final List<HistoryEntry> entries;
  const HistorySection(this.label, this.entries);
}

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  List<HistorySection> _groupEntries(List<HistoryEntry> entries) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final grouped = <String, List<HistoryEntry>>{};

    for (final entry in entries) {
      final entryDay =
      DateTime(entry.timestamp.year, entry.timestamp.month, entry.timestamp.day);
      final diffDays = today.difference(entryDay).inDays;

      final String label;
      if (diffDays == 0) {
        label = 'Today';
      } else if (diffDays == 1) {
        label = 'Yesterday';
      } else if (diffDays < 7) {
        label = 'Earlier this week';
      } else {
        label = '${entry.timestamp.day}/${entry.timestamp.month}/${entry.timestamp.year}';
      }

      grouped.putIfAbsent(label, () => []).add(entry);
    }

    return grouped.entries
        .map((e) => HistorySection(e.key, e.value))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final entries = appState.history;
        final sections = _groupEntries(entries);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'History',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (entries.isNotEmpty)
                    GestureDetector(
                      onTap: appState.clearHistory,
                      child: Text(
                        'Clear',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: entries.isEmpty
                  ? Center(
                child: Text(
                  'No transfers yet',
                  style: TextStyle(
                    fontSize: 17,
                    color: AppColors.textSecondary,
                  ),
                ),
              )
                  : ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  for (final section in sections) ...[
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
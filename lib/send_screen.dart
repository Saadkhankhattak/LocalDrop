import 'package:flutter/material.dart';

import 'app_colors.dart';

enum SendItemKind { file, photo }

class SendItem {
  final String name;
  final double sizeMb;
  final SendItemKind kind;
  const SendItem(this.name, this.sizeMb, this.kind);
}

class SendScreen extends StatefulWidget {
  const SendScreen({super.key});

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  // Mock data matching the design. Replace with real picker results.
  final List<SendItem> _items = [
    const SendItem('report.pdf', 2.1, SendItemKind.file),
    const SendItem('IMG_2041.jpg', 4.6, SendItemKind.photo),
    const SendItem('IMG_2042.jpg', 7.5, SendItemKind.photo),
  ];

  double get _totalMb => _items.fold(0.0, (sum, i) => sum + i.sizeMb);

  void _remove(int index) => setState(() => _items.removeAt(index));

  @override
  Widget build(BuildContext context) {
    final count = _items.length;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const Text(
                'Send',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Choose what to send',
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _SourceTile(
                      label: 'Files',
                      icon: Icons.table_rows_outlined,
                      onTap: () {
                        // TODO: open file picker.
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _SourceTile(
                      label: 'Photos',
                      icon: Icons.photo_size_select_actual_outlined,
                      onTap: () {
                        // TODO: open photo picker.
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _SourceTile(
                      label: 'Folder',
                      icon: Icons.crop_16_9_outlined,
                      onTap: () {
                        // TODO: open folder picker.
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _SourceTile(
                      label: 'Text',
                      icon: Icons.title_rounded,
                      onTap: () {
                        // TODO: open text input.
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                'Selected · $count ${count == 1 ? 'item' : 'items'} · '
                    '${_totalMb.toStringAsFixed(1)} MB',
                style: const TextStyle(
                  fontSize: 18,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < _items.length; i++) ...[
                _SelectedItemCard(
                  item: _items[i],
                  onRemove: () => _remove(i),
                ),
                if (i != _items.length - 1) const SizedBox(height: 16),
              ],
            ]),
          ),
        ),
      ],
    );
  }
}

class _SourceTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _SourceTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          height: 112,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 30, color: AppColors.accent),
              const SizedBox(height: 12),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectedItemCard extends StatelessWidget {
  final SendItem item;
  final VoidCallback onRemove;

  const _SelectedItemCard({required this.item, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final icon = item.kind == SendItemKind.photo
        ? Icons.photo_size_select_actual_outlined
        : Icons.table_rows_outlined;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.ringInner,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: AppColors.accent, size: 26),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.sizeMb.toStringAsFixed(1)} MB',
                  style: const TextStyle(
                    fontSize: 17,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded,
                color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
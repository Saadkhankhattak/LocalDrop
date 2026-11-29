import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _editDeviceName(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => const _DeviceNameDialog(),
    );
  }

  void _pickTheme(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _ThemeSheet(),
    );
  }

  Future<void> _pickSaveLocation(BuildContext context) async {
    final selectedDir = await FilePicker.getDirectoryPath();
    if (selectedDir == null || !context.mounted) return;

    // Verify the chosen directory is writable on Android
    try {
      final dir = Directory(selectedDir);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final probe = File('${dir.path}/.localdrop_probe');
      await probe.writeAsString('ok');
      await probe.delete();

      appState.setSaveLocation(selectedDir);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.card,
            content: Text(
              'Save location updated to ${appState.saveLocation}',
              style: TextStyle(color: AppColors.textPrimary),
            ),
          ),
        );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.card,
            content: Text(
              'Android restricted write access to that folder. Choose a folder inside Download, Pictures, or Movies.',
              style: TextStyle(color: AppColors.textPrimary),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final isCustomPath = appState.saveDirectoryPath != kDefaultSaveDir;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Text(
                'Settings',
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
                  _SettingCard(
                    title: 'Device name',
                    subtitle: appState.deviceName,
                    trailing: Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 17,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    onTap: () => _editDeviceName(context),
                  ),
                  const SizedBox(height: 16),
                  _SettingCard(
                    title: 'Theme',
                    subtitle: appState.themeLabel,
                    trailing: Icon(Icons.chevron_right_rounded,
                        color: AppColors.textSecondary),
                    onTap: () => _pickTheme(context),
                  ),
                  const SizedBox(height: 16),
                  _SettingCard(
                    title: 'Save location',
                    subtitle: appState.saveLocation,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCustomPath)
                          IconButton(
                            tooltip: 'Reset to default',
                            onPressed: appState.resetSaveLocation,
                            icon: Icon(
                              Icons.restart_alt_rounded,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        Icon(Icons.chevron_right_rounded,
                            color: AppColors.textSecondary),
                      ],
                    ),
                    onTap: () => _pickSaveLocation(context),
                  ),
                  const SizedBox(height: 16),
                  _SettingCard(
                    title: 'Quick save',
                    subtitle: 'Skip accept prompt',
                    trailing: Switch(
                      value: appState.quickSave,
                      onChanged: appState.setQuickSave,
                      thumbColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                      trackColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                            ? AppColors.accent
                            : AppColors.ringMid,
                      ),
                      trackOutlineColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                            ? Colors.transparent
                            : AppColors.border,
                      ),
                    ),
                    onTap: () => appState.setQuickSave(!appState.quickSave),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SettingCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  const _SettingCard({
    required this.title,
    required this.subtitle,
    required this.trailing,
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
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _DeviceNameDialog extends StatefulWidget {
  const _DeviceNameDialog();

  @override
  State<_DeviceNameDialog> createState() => _DeviceNameDialogState();
}

class _DeviceNameDialogState extends State<_DeviceNameDialog> {
  late final TextEditingController _controller =
  TextEditingController(text: appState.deviceName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    appState.setDeviceName(name);
    Navigator.pop(context);
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: color, width: 1.5),
  );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: AppColors.border),
      ),
      title: Text(
        'Device name',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This is the name other devices see when they send to you.',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            maxLength: 24,
            textCapitalization: TextCapitalization.words,
            cursorColor: AppColors.accent,
            style: TextStyle(fontSize: 18, color: AppColors.textPrimary),
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              hintText: 'Device name',
              hintStyle: TextStyle(color: AppColors.textSecondary),
              counterStyle: TextStyle(color: AppColors.textSecondary),
              enabledBorder: _border(AppColors.border),
              focusedBorder: _border(AppColors.accent),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child:
          Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, _) {
            final enabled = value.text.trim().isNotEmpty;
            return TextButton(
              onPressed: enabled ? _save : null,
              child: Text(
                'Save',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: enabled ? AppColors.accent : AppColors.textSecondary,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ThemeSheet extends StatelessWidget {
  const _ThemeSheet();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Material(
              color: Colors.transparent,
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Theme',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _ThemeOption(
                        id: kSystemThemeId,
                        name: 'System',
                        subtitle: 'Match your device',
                        swatch: const _SystemSwatch(),
                      ),
                      for (final p in AppPalettes.all)
                        _ThemeOption(
                          id: p.id,
                          name: p.name,
                          subtitle: p.isDark ? 'Dark' : 'Light',
                          swatch: _PaletteSwatch(palette: p),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final String id;
  final String name;
  final String subtitle;
  final Widget swatch;

  const _ThemeOption({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.swatch,
  });

  @override
  Widget build(BuildContext context) {
    final selected = appState.themeId == id;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => appState.setTheme(id),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.accent : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              swatch,
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, color: AppColors.accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaletteSwatch extends StatelessWidget {
  final AppPalette palette;
  const _PaletteSwatch({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Center(
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: palette.card,
            shape: BoxShape.circle,
            border: Border.all(color: palette.accent, width: 3),
          ),
        ),
      ),
    );
  }
}

class _SystemSwatch extends StatelessWidget {
  const _SystemSwatch();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              children: [
                Expanded(child: ColoredBox(color: AppPalettes.mint.bg)),
                Expanded(child: ColoredBox(color: AppPalettes.daylight.bg)),
              ],
            ),
            const Icon(Icons.brightness_6_rounded,
                size: 24, color: Color(0xFF7A8A86)),
          ],
        ),
      ),
    );
  }
}
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

const _modes = [
  (ThemeMode.system, 'System', Icons.brightness_auto_rounded),
  (ThemeMode.light, 'Light', Icons.light_mode_rounded),
  (ThemeMode.dark, 'Dark', Icons.dark_mode_rounded),
];

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _showCustomColorDialog(
    BuildContext context,
    WidgetRef ref,
    Color current,
  ) async {
    var hsl = HSLColor.fromColor(current);
    final chosen = await showDialog<Color>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final preview = hsl.toColor();
          return AlertDialog(
            title: const Text('Custom Theme Color'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 52,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: preview,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const SizedBox(width: 48, child: Text('Hue')),
                    Expanded(
                      child: Slider(
                        value: hsl.hue,
                        min: 0,
                        max: 360,
                        activeColor: preview,
                        onChanged: (v) =>
                            setState(() => hsl = hsl.withHue(v)),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const SizedBox(width: 48, child: Text('Sat')),
                    Expanded(
                      child: Slider(
                        value: hsl.saturation,
                        min: 0.2,
                        max: 1.0,
                        activeColor: preview,
                        onChanged: (v) =>
                            setState(() => hsl = hsl.withSaturation(v)),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const SizedBox(width: 48, child: Text('Light')),
                    Expanded(
                      child: Slider(
                        value: hsl.lightness,
                        min: 0.3,
                        max: 0.7,
                        activeColor: preview,
                        onChanged: (v) =>
                            setState(() => hsl = hsl.withLightness(v)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, preview),
                child: const Text('Apply'),
              ),
            ],
          );
        },
      ),
    );
    if (chosen != null) {
      await ref.read(themeAccentProvider.notifier).setAccent(chosen);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;
    final mode = ref.watch(themeModeProvider);
    final accent = ref.watch(themeAccentProvider);

    return Scaffold(
      body: WarmBackground(
        child: SafeArea(
          child: PageContainer(
            child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Settings', style: t.headlineSmall),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Appearance', style: t.titleMedium),
                    const SizedBox(height: 4),
                    Text('Choose how DocuMind AI looks', style: t.bodySmall),
                    const SizedBox(height: 14),
                    Row(
                      children: _modes.map((m) {
                        final selected = mode == m.$1;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: _HoverModeCard(
                              icon: m.$3,
                              label: m.$2,
                              selected: selected,
                              c: c,
                              onTap: () => ref
                                  .read(themeModeProvider.notifier)
                                  .setMode(m.$1),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    Text('Custom Theme Color', style: t.titleSmall),
                    const SizedBox(height: 4),
                    Text('Pick a preset or create your own color',
                        style: t.bodySmall),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ...kThemePresets.map((preset) {
                          final selected =
                              accent.toARGB32() == preset.$2.toARGB32();
                          return Tooltip(
                            message: preset.$1,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => ref
                                  .read(themeAccentProvider.notifier)
                                  .setAccent(preset.$2),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: preset.$2,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected
                                        ? c.text
                                        : Colors.transparent,
                                    width: 2.5,
                                  ),
                                ),
                                child: selected
                                    ? const Icon(Icons.check_rounded,
                                        size: 18, color: Colors.white)
                                    : null,
                              ),
                            ),
                          );
                        }),
                        OutlinedButton.icon(
                          onPressed: () =>
                              _showCustomColorDialog(context, ref, accent),
                          icon: const Icon(Icons.palette_outlined, size: 18),
                          label: const Text('Custom'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Backend', style: t.titleMedium),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.dns_outlined, size: 18, color: c.primary),
                        const SizedBox(width: 8),
                        Expanded(child: Text(kBaseUrl, style: t.bodyMedium)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                onTap: () => context.go('/welcome?preview=1'),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        gradient: c.primaryGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.auto_stories_rounded,
                          size: 18, color: c.onOrange),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('DocuMind AI', style: t.titleMedium),
                          Text('Version 1.0.0 · View welcome screen', style: t.bodySmall),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: c.muted),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded, color: c.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Account', style: t.titleMedium),
                          Text(
                            FirebaseAuth.instance.currentUser?.email ??
                                'Signed in',
                            style: t.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                        ref.invalidate(documentsProvider);
                        ref.invalidate(chatsProvider);
                        if (context.mounted) context.go('/welcome');
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.error,
                        side: BorderSide(color: c.error.withValues(alpha: 0.4)),
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 17),
                      label: const Text('Sign Out'),
                    ),
                  ],
                ),
              ),
            ]
                .animate(interval: 55.ms)
                .fadeIn(duration: 280.ms, curve: Curves.easeOutCubic)
                .slideY(begin: 0.04, end: 0, duration: 280.ms),
            ),
          ),
        ),
      ),
    );
  }
}

class _HoverModeCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final AppColors c;
  final VoidCallback onTap;

  const _HoverModeCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.c,
    required this.onTap,
  });

  @override
  State<_HoverModeCard> createState() => _HoverModeCardState();
}

class _HoverModeCardState extends State<_HoverModeCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final selected = widget.selected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: selected ? c.primaryGradient : null,
            color: selected
                ? null
                : (_hovered ? c.primary.withValues(alpha: 0.14) : c.bg),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : (_hovered ? c.primary : c.border),
              width: _hovered && !selected ? 1.3 : 1.0,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: c.primary.withValues(alpha: 0.22),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Icon(
                widget.icon,
                size: 20,
                color: selected
                    ? c.onOrange
                    : (_hovered ? c.primary : c.muted),
              ),
              const SizedBox(height: 6),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? c.onOrange
                      : (_hovered ? c.primary : c.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

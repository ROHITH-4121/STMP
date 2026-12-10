import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/theme_provider.dart';

class ThemeSettingsScreen extends StatelessWidget {
  const ThemeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final primary = themeProvider.primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Theme & Appearance'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Brightness Mode ──────────────────────────────────────────
          _sectionHeader(context, 'Brightness Mode', Icons.wb_sunny_outlined),
          const SizedBox(height: 12),
          Row(
            children: [
              _brightnessTile(context, themeProvider, AppBrightnessMode.light,
                  Icons.light_mode, 'Light'),
              const SizedBox(width: 10),
              _brightnessTile(context, themeProvider, AppBrightnessMode.dark,
                  Icons.dark_mode, 'Dark'),
              const SizedBox(width: 10),
              _brightnessTile(context, themeProvider, AppBrightnessMode.system,
                  Icons.brightness_auto, 'System'),
            ],
          ),

          const SizedBox(height: 28),

          // ── Color Themes ─────────────────────────────────────────────
          _sectionHeader(context, 'Color Theme', Icons.palette_outlined),
          const SizedBox(height: 12),
          _buildColorThemeGrid(context, themeProvider),

          const SizedBox(height: 28),

          // ── Gradient Theme Preview ───────────────────────────────────
          _sectionHeader(context, 'Cosmic Gradient Theme', Icons.auto_awesome),
          const SizedBox(height: 12),
          _buildGradientThemeTile(context, themeProvider),

          const SizedBox(height: 28),

          // ── Dashboard Customization ──────────────────────────────────
          _sectionHeader(context, 'Dashboard Customization', Icons.dashboard_customize_outlined),
          const SizedBox(height: 12),

          _buildCard(context,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Font Size
                  _buildSlider(
                    context,
                    icon: Icons.text_fields,
                    label: 'Font Size',
                    value: themeProvider.fontSize,
                    min: 0.8,
                    max: 1.4,
                    divisions: 6,
                    valueLabel: themeProvider.fontSize == 1.0
                        ? 'Normal'
                        : themeProvider.fontSize < 1.0
                            ? 'Small'
                            : 'Large',
                    onChanged: themeProvider.setFontSize,
                  ),
                  const Divider(height: 24),
                  // Corner Radius
                  _buildSlider(
                    context,
                    icon: Icons.rounded_corner,
                    label: 'Corner Radius',
                    value: themeProvider.cornerRadius,
                    min: 0,
                    max: 32,
                    divisions: 8,
                    valueLabel: '${themeProvider.cornerRadius.round()}px',
                    onChanged: themeProvider.setCornerRadius,
                  ),
                  const Divider(height: 24),
                  // Animation Speed
                  _buildSlider(
                    context,
                    icon: Icons.animation,
                    label: 'Animation Speed',
                    value: themeProvider.animationSpeed,
                    min: 0.5,
                    max: 2.0,
                    divisions: 6,
                    valueLabel: '${themeProvider.animationSpeed.toStringAsFixed(1)}x',
                    onChanged: themeProvider.setAnimationSpeed,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          _buildCard(context,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.view_compact_alt, color: primary),
                  title: const Text('Compact Mode'),
                  subtitle: const Text('Reduce spacing for more content'),
                  value: themeProvider.compactMode,
                  onChanged: themeProvider.setCompactMode,
                ),
                SwitchListTile(
                  secondary: Icon(Icons.grid_view, color: primary),
                  title: const Text('Grid View'),
                  subtitle: const Text('Show tasks in a grid layout'),
                  value: themeProvider.gridView,
                  onChanged: themeProvider.setGridView,
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // ── Preview Card ─────────────────────────────────────────────
          _sectionHeader(context, 'Live Preview', Icons.preview_outlined),
          const SizedBox(height: 12),
          _buildPreviewCard(context, themeProvider),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title, IconData icon) {
    final primary = Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        Icon(icon, size: 18, color: primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: primary,
          ),
        ),
      ],
    );
  }

  Widget _brightnessTile(
    BuildContext context,
    ThemeProvider provider,
    AppBrightnessMode mode,
    IconData icon,
    String label,
  ) {
    final selected = provider.brightnessMode == mode;
    final primary = Theme.of(context).colorScheme.primary;
    return Expanded(
      child: GestureDetector(
        onTap: () => provider.setBrightnessMode(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: selected ? primary.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? primary : Colors.grey.withValues(alpha: 0.3),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: selected ? primary : Colors.grey, size: 26),
              const SizedBox(height: 6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? primary : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildColorThemeGrid(BuildContext context, ThemeProvider provider) {
    final themes = AppColorTheme.values.where((t) => t != AppColorTheme.gradient).toList();
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: themes.map((theme) {
        final color = ThemeProvider.seedColors[theme]!;
        final name = ThemeProvider.themeNames[theme]!;
        final selected = provider.colorTheme == theme;
        return GestureDetector(
          onTap: () => provider.setColorTheme(theme),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 80,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: selected ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? color : Colors.transparent,
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: 0.4),
                            blurRadius: selected ? 12 : 4,
                            spreadRadius: selected ? 2 : 0,
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      const Icon(Icons.check, color: Colors.white, size: 18),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  name.split(' ').last,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    color: selected ? color : null,
                  ),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildGradientThemeTile(BuildContext context, ThemeProvider provider) {
    final selected = provider.colorTheme == AppColorTheme.gradient;
    return GestureDetector(
      onTap: () => provider.setColorTheme(AppColorTheme.gradient),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 80,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6C63FF), Color(0xFFE91E63), Color(0xFFFF9800)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: selected
              ? Border.all(color: Colors.white, width: 2.5)
              : null,
          boxShadow: selected
              ? [
                  const BoxShadow(
                    color: Color(0x506C63FF),
                    blurRadius: 16,
                    spreadRadius: 2,
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (selected)
              const Icon(Icons.check_circle, color: Colors.white, size: 22),
            if (selected) const SizedBox(width: 10),
            Text(
              'Cosmic Gradient',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewCard(BuildContext context, ThemeProvider provider) {
    final primary = Theme.of(context).colorScheme.primary;
    final radius = provider.cornerRadius;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.1),
            blurRadius: 16,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(radius * 0.6),
                ),
                child: Icon(Icons.task_alt, color: primary, size: 18),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Task Preview Card',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 14 * provider.fontSize)),
                  Text('Due today • High Priority',
                      style: GoogleFonts.inter(
                          fontSize: 11 * provider.fontSize,
                          color: Colors.grey)),
                ],
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('High',
                    style: GoogleFonts.inter(
                      color: Colors.orange,
                      fontSize: 11 * provider.fontSize,
                      fontWeight: FontWeight.bold,
                    )),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 0.65,
              child: Container(
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '65% complete',
            style: GoogleFonts.inter(fontSize: 11 * provider.fontSize, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildSlider(
    BuildContext context, {
    required IconData icon,
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String valueLabel,
    required ValueChanged<double> onChanged,
  }) {
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: primary),
            const SizedBox(width: 10),
            Text(label,
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w500, fontSize: 14)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(valueLabel,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    color: primary,
                    fontSize: 12,
                  )),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildCard(BuildContext context, {required Widget child}) {
    return Card(margin: EdgeInsets.zero, child: child);
  }
}

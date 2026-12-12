import 'package:material_ui/material_ui.dart';

/// Editorial header used across Auth setup, PIN creation, lock, and recovery
/// screens.
class AuthHeaderSection extends StatelessWidget {
  const AuthHeaderSection({
    required this.icon,
    required this.title,
    this.subtitle,
    this.badge,
    this.centered = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? badge;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final align = centered
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    final textAlign = centered ? TextAlign.center : TextAlign.start;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, size: 24, color: colorScheme.onPrimaryContainer),
        ),
        if (badge != null) ...[const SizedBox(height: 12), badge!],
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: textAlign,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: colorScheme.onSurface,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            textAlign: textAlign,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}

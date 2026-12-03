import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Banner informasi jujur yang menandakan tampilan masih menggunakan data demo Fase 1.
class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({
    super.key,
    required this.message,
    this.showEmptyToggle = false,
    this.isEmptyPreview = false,
    this.onToggleEmptyPreview,
  });

  final String message;
  final bool showEmptyToggle;
  final bool isEmptyPreview;
  final ValueChanged<bool>? onToggleEmptyPreview;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.secondary.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: scheme.onSecondaryContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSecondaryContainer,
                height: 1.35,
              ),
            ),
          ),
          if (showEmptyToggle && onToggleEmptyPreview != null) ...[
            const SizedBox(width: AppSpacing.sm),
            ActionChip(
              visualDensity: VisualDensity.compact,
              label: Text(
                isEmptyPreview ? 'Lihat Demo' : 'Lihat Kosong',
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () => onToggleEmptyPreview!(!isEmptyPreview),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// A compact status within the existing guest screens; never replaces access
/// to the app navigation, local maps or bundled information.
class GuestStatus extends StatelessWidget {
  const GuestStatus({
    super.key,
    required this.message,
    this.retry,
    this.detail,
    this.loading = false,
    this.padding = const EdgeInsets.all(16),
  });

  final String message;
  final VoidCallback? retry;
  final String? detail;
  final bool loading;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (loading) ...[
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      message,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              if (detail != null) ...[
                const SizedBox(height: 8),
                Text(detail!, style: Theme.of(context).textTheme.bodySmall),
              ],
              if (retry != null)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                  ),
                  onPressed: retry,
                  child: Text(tr('guest.retry')),
                ),
            ],
          ),
        ),
      );
}

import 'package:flutter/material.dart';

/// Service for showing in-app notifications (toast/snackbars)
/// Used when user clicks "Later" on notification
class AppNotificationService {
  static final List<OverlayEntry> _activeNotifications = [];

  /// Show a top-right notification that auto-dismisses after 4 seconds
  static void showTopNotification(
    BuildContext context, {
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    final overlayState = Overlay.of(context);
    
    late OverlayEntry entry;
    
    entry = OverlayEntry(
      builder: (context) => Positioned(
        top: 60,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: _buildNotificationWidget(
            message: message,
            actionLabel: actionLabel,
            onAction: onAction,
            onClose: () => _removeNotification(entry),
          ),
        ),
      ),
    );

    _activeNotifications.add(entry);
    overlayState.insert(entry);

    // Auto-dismiss after duration
    Future.delayed(duration, () {
      if (_activeNotifications.contains(entry)) {
        _removeNotification(entry);
      }
    });
  }

  static void _removeNotification(OverlayEntry entry) {
    entry.remove();
    _activeNotifications.remove(entry);
  }

  static Widget _buildNotificationWidget({
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
    required VoidCallback onClose,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset((1 - value) * 400, 0),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF2c3e50),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Expense Saved',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: onAction,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF667eea),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onClose,
              child: const Icon(
                Icons.close,
                color: Colors.white54,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

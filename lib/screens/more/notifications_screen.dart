import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/app_state.dart';

class NotificationsScreen extends StatelessWidget {
  final AppState appState;
  const NotificationsScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final list = appState.notifications;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Refresh notifications',
            icon: const Icon(Icons.refresh),
            onPressed: appState.loadNotifications,
          ),
        ],
      ),
      body: list.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'You are all caught up!\nMatch invitations, team invites, and tournament updates will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final n = list[i];
                final isPending = n.status == 'pending';
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  color: n.isRead ? null : AppColors.stadiumEmerald.withValues(alpha: 0.25),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              n.type.contains('invite')
                                  ? Icons.mail
                                  : Icons.notifications_active,
                              color: AppColors.trophyGold,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                n.title,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            if (!n.isRead)
                              TextButton(
                                onPressed: () => appState.markNotificationRead(n),
                                child: const Text('Mark read'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(n.body, style: const TextStyle(color: Colors.white70)),
                        if (isPending) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(minimumSize: const Size(0, 40)),
                                  onPressed: () =>
                                      appState.markNotificationRead(n, newStatus: 'accepted'),
                                  child: const Text('Accept'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                                  onPressed: () =>
                                      appState.markNotificationRead(n, newStatus: 'declined'),
                                  child: const Text('Decline'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

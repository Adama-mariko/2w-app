import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../models/app_notification.dart';
import '../repositories/notifications_repository.dart';
import '../view_model/notifications_view_model.dart';

/// Écran 26 : Notifications, groupées par jour ; les non lues sur fond orange doux.
class NotificationsView extends StatefulWidget {
  const NotificationsView({this.viewModel, super.key});

  final NotificationsViewModel? viewModel;

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  late final NotificationsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ??
        NotificationsViewModel(repository: sl<NotificationsRepository>());
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<NotificationsViewModel>(
        builder: (context, vm, _) => Scaffold(
          appBar: AppBar(
            centerTitle: true,
            title: const Text('Notifications'),
            actions: [
              IconButton(
                key: const ValueKey('mark_all_read'),
                tooltip: 'Tout marquer comme lu',
                onPressed: vm.unreadCount == 0 ? null : vm.markAllRead,
                icon: const Icon(Icons.done_all_rounded),
              ),
            ],
          ),
          body: SafeArea(child: _body(vm)),
        ),
      ),
    );
  }

  Widget _body(NotificationsViewModel vm) {
    if (!vm.hasLoaded) return const Center(child: CircularProgressIndicator());
    if (vm.hasFailed) {
      return _Message(
        icon: Icons.cloud_off_outlined,
        title: 'Notifications indisponibles',
        text:
            'Vérifiez votre connexion, puis tirez vers le bas pour réessayer.',
        messageKey: 'notifications_error',
        onRefresh: vm.load,
      );
    }
    if (vm.isEmpty) {
      return _Message(
        icon: Icons.notifications_none_rounded,
        title: 'Aucune notification',
        text:
            'Vos alertes (paiements reçus, compte marchand…) apparaîtront ici.',
        messageKey: 'notifications_empty',
        onRefresh: vm.load,
      );
    }
    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          for (final group in vm.groups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 8),
              child: Text(
                group.title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            for (final item in group.items)
              _NotificationTile(item: item, onTap: () => vm.open(item)),
          ],
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  /// Vert pour l'argent reçu, orange pour le reste (comme la maquette).
  (IconData, Color) get _look => switch (item.kind) {
    NotificationKind.cashReceived ||
    NotificationKind.topUp => (Icons.arrow_downward_rounded, AppColors.credit),
    NotificationKind.merchantValidated => (
      Icons.check_rounded,
      AppColors.primary,
    ),
    NotificationKind.merchantRejected => (Icons.close_rounded, AppColors.debit),
    NotificationKind.other => (Icons.star_rounded, AppColors.primary),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _look;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: item.read ? Colors.transparent : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: ValueKey('notification_${item.id}'),
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        item.kind == NotificationKind.cashReceived ||
                            item.kind == NotificationKind.topUp
                        ? color.withValues(alpha: 0.14)
                        : AppColors.primarySoft,
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      if (item.body.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${item.body} · ${formatTime(item.createdAt)}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 2),
                        Text(
                          formatTime(item.createdAt),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.text,
    required this.messageKey,
    required this.onRefresh,
  });

  final IconData icon;
  final String title;
  final String text;
  final String messageKey;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        children: [
          const SizedBox(height: 64),
          Icon(icon, size: 56, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text(
            title,
            key: ValueKey(messageKey),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(height: 1.4, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

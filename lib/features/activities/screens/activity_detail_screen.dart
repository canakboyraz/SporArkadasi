import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/config/supabase_config.dart';
import '../providers/activity_provider.dart';
import '../../chat/screens/chat_screen.dart';

class ActivityDetailScreen extends ConsumerWidget {
  final String activityId;

  const ActivityDetailScreen({
    super.key,
    required this.activityId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityAsync = ref.watch(activityProvider(activityId));
    final currentUserId = SupabaseConfig.client.auth.currentUser?.id;

    return Scaffold(
      body: activityAsync.when(
        data: (activity) {
          if (activity == null) {
            return const Center(child: Text('Aktivite bulunamadı'));
          }

          final isCreator = activity.creatorId == currentUserId;
          final isParticipant = activity.participants?.any(
                (p) => p['user_id'] == currentUserId && p['status'] == 'approved',
              ) ??
              false;
          final hasPendingRequest = activity.participants?.any(
                (p) => p['user_id'] == currentUserId && p['status'] == 'pending',
              ) ??
              false;

          return CustomScrollView(
            slivers: [
              _buildAppBar(context, activity),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(context, activity),
                      const SizedBox(height: 24),
                      _buildDescription(context, activity),
                      const SizedBox(height: 24),
                      _buildDetails(context, activity),
                      const SizedBox(height: 24),
                      _buildParticipants(context, activity, isCreator),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text('Hata: ${error.toString()}'),
        ),
      ),
      bottomNavigationBar: activityAsync.when(
        data: (activity) {
          if (activity == null) return null;

          final isCreator = activity.creatorId == currentUserId;
          final isParticipant = activity.participants?.any(
                (p) => p['user_id'] == currentUserId && p['status'] == 'approved',
              ) ??
              false;
          final hasPendingRequest = activity.participants?.any(
                (p) => p['user_id'] == currentUserId && p['status'] == 'pending',
              ) ??
              false;

          return _buildBottomBar(
            context,
            ref,
            activity,
            isCreator,
            isParticipant,
            hasPendingRequest,
          );
        },
        loading: () => null,
        error: (_, __) => null,
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, activity) {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: AppTheme.primaryGradient,
          ),
          child: Center(
            child: Icon(
              Icons.sports_tennis,
              size: 80,
              color: Colors.white.withOpacity(0.3),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, activity) {
    final dateFormat = DateFormat('dd MMMM yyyy, EEEE', 'tr_TR');
    final timeFormat = DateFormat('HH:mm', 'tr_TR');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Spor türü badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            activity.sportType,
            style: const TextStyle(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Başlık
        Text(
          activity.title,
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: 8),

        // Tarih ve saat
        Row(
          children: [
            const Icon(Icons.calendar_today, size: 20, color: AppTheme.textSecondaryColor),
            const SizedBox(width: 8),
            Text(
              dateFormat.format(activity.dateTime),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.access_time, size: 20, color: AppTheme.textSecondaryColor),
            const SizedBox(width: 8),
            Text(
              timeFormat.format(activity.dateTime),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDescription(BuildContext context, activity) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Açıklama',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          activity.description,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }

  Widget _buildDetails(BuildContext context, activity) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detaylar',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          _buildDetailRow(
            Icons.location_on,
            'Konum',
            activity.locationName,
          ),
          const Divider(height: 24),
          _buildDetailRow(
            Icons.people,
            'Katılımcı',
            '${activity.currentParticipants}/${activity.maxParticipants}',
          ),
          const Divider(height: 24),
          _buildDetailRow(
            Icons.bar_chart,
            'Seviye',
            activity.skillLevel,
          ),
          const Divider(height: 24),
          _buildDetailRow(
            Icons.wc,
            'Cinsiyet',
            activity.genderPreference,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primaryColor),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondaryColor,
                fontSize: 12,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildParticipants(BuildContext context, activity, bool isCreator) {
    final participants = activity.participants ?? [];
    final approvedParticipants = participants.where((p) => p['status'] == 'approved').toList();
    final pendingParticipants = participants.where((p) => p['status'] == 'pending').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Katılımcılar (${approvedParticipants.length})',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),

        // Onaylı katılımcılar
        ...approvedParticipants.map((p) {
          final user = p['user'] ?? {};
          return ListTile(
            leading: CircleAvatar(
              backgroundImage: user['avatar_url'] != null
                  ? NetworkImage(user['avatar_url'])
                  : null,
              child: user['avatar_url'] == null
                  ? Text(user['full_name']?[0] ?? '?')
                  : null,
            ),
            title: Text(user['full_name'] ?? 'Bilinmeyen'),
            trailing: p['user_id'] == activity.creatorId
                ? const Chip(
                    label: Text('Organizatör'),
                    backgroundColor: AppTheme.primaryColor,
                    labelStyle: TextStyle(color: Colors.white, fontSize: 12),
                  )
                : null,
          );
        }),

        // Bekleyen istekler (sadece organizatör görür)
        if (isCreator && pendingParticipants.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Bekleyen İstekler (${pendingParticipants.length})',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          ...pendingParticipants.map((p) {
            final user = p['user'] ?? {};
            return ListTile(
              leading: CircleAvatar(
                backgroundImage: user['avatar_url'] != null
                    ? NetworkImage(user['avatar_url'])
                    : null,
                child: user['avatar_url'] == null
                    ? Text(user['full_name']?[0] ?? '?')
                    : null,
              ),
              title: Text(user['full_name'] ?? 'Bilinmeyen'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.check, color: AppTheme.secondaryColor),
                    onPressed: () {
                      // TODO: Onayla
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.errorColor),
                    onPressed: () {
                      // TODO: Reddet
                    },
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    WidgetRef ref,
    activity,
    bool isCreator,
    bool isParticipant,
    bool hasPendingRequest,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Chat butonu (sadece katılımcılar ve organizatör görür)
            if (isCreator || isParticipant)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(activityId: activity.id),
                      ),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Sohbet'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),

            if (isCreator || isParticipant) const SizedBox(width: 12),

            // Katılım/İptal butonu
            Expanded(
              flex: 2,
              child: _buildActionButton(
                context,
                ref,
                activity,
                isCreator,
                isParticipant,
                hasPendingRequest,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    WidgetRef ref,
    activity,
    bool isCreator,
    bool isParticipant,
    bool hasPendingRequest,
  ) {
    if (isCreator) {
      return ElevatedButton(
        onPressed: () {
          // TODO: Aktiviteyi iptal et
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.errorColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: const Text('Aktiviteyi İptal Et'),
      );
    }

    if (isParticipant) {
      return ElevatedButton(
        onPressed: () {
          // TODO: Aktiviteden ayrıl
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.errorColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: const Text('Ayrıl'),
      );
    }

    if (hasPendingRequest) {
      return ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: const Text('İstek Gönderildi'),
      );
    }

    if (activity.isFull) {
      return ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: const Text('Aktivite Dolu'),
      );
    }

    return ElevatedButton(
      onPressed: () async {
        try {
          final service = ref.read(activityServiceProvider);
          await service.joinActivity(activity.id);

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Katılım isteği gönderildi'),
                backgroundColor: AppTheme.secondaryColor,
              ),
            );
            ref.invalidate(activityProvider(activity.id));
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Hata: ${e.toString()}'),
                backgroundColor: AppTheme.errorColor,
              ),
            );
          }
        }
      },
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      child: const Text('Katıl'),
    );
  }
}

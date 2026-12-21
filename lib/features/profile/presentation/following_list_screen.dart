import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/user_profile_model.dart';
import 'profile_providers.dart';

class FollowingListScreen extends ConsumerStatefulWidget {
  const FollowingListScreen({
    super.key,
    required this.userId,
  });

  final String userId;

  @override
  ConsumerState<FollowingListScreen> createState() =>
      _FollowingListScreenState();
}

class _FollowingListScreenState extends ConsumerState<FollowingListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _busyUserIds = <String>{};
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<UserProfileModel> _applyFilter(List<UserProfileModel> users) {
    final needle = _query.trim().toLowerCase();
    if (needle.isEmpty) return users;
    final handleNeedle = needle.replaceFirst(RegExp(r'^@+'), '');
    return users.where((user) {
      return user.displayName.toLowerCase().contains(needle) ||
          user.username.toLowerCase().contains(handleNeedle);
    }).toList();
  }

  Future<bool> _confirmUnfollow(UserProfileModel user) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Bỏ theo dõi ${user.displayName}?'),
          content: Text(
            'Bài đăng của ${user.handle.isNotEmpty ? user.handle : user.displayName} sẽ không còn nằm trong danh sách bạn theo dõi.',
          ),
          actions: [
            TextButton(
              key: const Key('following_unfollow_cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              key: const Key('following_unfollow_confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Bỏ theo dõi'),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  Future<void> _toggleFollow(
    UserProfileModel user, {
    required bool isFollowing,
  }) async {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng đăng nhập để theo dõi.')),
      );
      return;
    }
    if (_busyUserIds.contains(user.uid)) return;

    if (isFollowing) {
      final confirmed = await _confirmUnfollow(user);
      if (!confirmed || !mounted) return;
    }

    setState(() => _busyUserIds.add(user.uid));
    try {
      await ref.read(profileRepositoryProvider).toggleFollow(
            currentUserId: authUser.uid,
            targetUserId: user.uid,
          );
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể cập nhật theo dõi: $message')),
      );
    } finally {
      if (mounted) {
        setState(() => _busyUserIds.remove(user.uid));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final followingAsync = ref.watch(followingListProvider(widget.userId));
    final totalCount = followingAsync.value?.length;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: Text(
          totalCount == null ? 'Đã follow' : 'Đã follow ($totalCount)',
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: followingAsync.when(
          loading: () => const Center(
            key: Key('following_loading'),
            child: CircularProgressIndicator(),
          ),
          error: (error, _) => _FollowingErrorView(
            onRetry: () => ref.invalidate(followingListProvider(widget.userId)),
          ),
          data: (users) {
            if (users.isEmpty) {
              return const _FollowingEmptyView(
                key: Key('following_empty'),
                icon: Icons.people_outline_rounded,
                title: 'Chưa theo dõi ai',
                subtitle:
                    'Những người được theo dõi sẽ xuất hiện tại đây.',
              );
            }

            final filtered = _applyFilter(users);

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    key: const Key('following_search_field'),
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'Tìm theo tên hoặc @username',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              key: const Key('following_search_clear'),
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            ),
                      isDense: true,
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.6),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? const _FollowingEmptyView(
                          key: Key('following_no_results'),
                          icon: Icons.search_off_rounded,
                          title: 'Không tìm thấy kết quả',
                          subtitle: 'Thử tìm bằng tên hoặc @username khác.',
                        )
                      : ListView.separated(
                          key: const Key('following_list'),
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const Divider(
                            height: 1,
                            indent: 72,
                          ),
                          itemBuilder: (context, index) {
                            final user = filtered[index];
                            return _FollowingTile(
                              key: Key('following_tile_${user.uid}'),
                              user: user,
                              isBusy: _busyUserIds.contains(user.uid),
                              onOpenProfile: () =>
                                  context.push('/users/${user.uid}'),
                              onToggleFollow: (isFollowing) => _toggleFollow(
                                user,
                                isFollowing: isFollowing,
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FollowingTile extends ConsumerWidget {
  const _FollowingTile({
    super.key,
    required this.user,
    required this.isBusy,
    required this.onOpenProfile,
    required this.onToggleFollow,
  });

  final UserProfileModel user;
  final bool isBusy;
  final VoidCallback onOpenProfile;
  final ValueChanged<bool> onToggleFollow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final isSelf = currentUid != null && currentUid == user.uid;
    final isFollowing = ref.watch(isFollowingProvider(user.uid)).value ?? false;

    return ListTile(
      onTap: onOpenProfile,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: colors.surfaceContainerHighest,
        backgroundImage: user.avatarUrl.isNotEmpty
            ? CachedNetworkImageProvider(user.avatarUrl)
            : null,
        onBackgroundImageError: user.avatarUrl.isNotEmpty ? (_, _) {} : null,
        child: user.avatarUrl.isEmpty
            ? Text(
                user.displayName.isNotEmpty
                    ? user.displayName[0].toUpperCase()
                    : '?',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              )
            : null,
      ),
      title: Text(
        user.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: user.handle.isEmpty
          ? null
          : Text(
              user.handle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
      trailing: isSelf
          ? null
          : SizedBox(
              width: 108,
              height: 34,
              child: isFollowing
                  ? OutlinedButton(
                      key: Key('following_button_${user.uid}'),
                      onPressed: isBusy ? null : () => onToggleFollow(true),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        visualDensity: VisualDensity.compact,
                      ),
                      child: isBusy
                          ? const _ButtonSpinner()
                          : const Text('Đang follow'),
                    )
                  : FilledButton(
                      key: Key('follow_button_${user.uid}'),
                      onPressed: isBusy ? null : () => onToggleFollow(false),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        visualDensity: VisualDensity.compact,
                      ),
                      child: isBusy
                          ? const _ButtonSpinner()
                          : const Text('Follow'),
                    ),
            ),
    );
  }
}

class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }
}

class _FollowingEmptyView extends StatelessWidget {
  const _FollowingEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FollowingErrorView extends StatelessWidget {
  const _FollowingErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      key: const Key('following_error'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 40, color: colors.error),
            const SizedBox(height: 12),
            Text(
              'Không thể tải danh sách theo dõi.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              key: const Key('following_retry_button'),
              onPressed: onRetry,
              child: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}

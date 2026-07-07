import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'dart:async';

import '../app_theme.dart';
import '../common_functions.dart';
import '../messaging_service.dart';
import '../widget/responsive_form_widgets.dart';

void openMessagesPage(
  BuildContext context, {
  required String userRole,
  required String userName,
  required String branch,
  String? section,
  List<String>? branches,
}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => MessagesPage(
        userRole: userRole,
        userName: userName,
        branch: branch,
        section: section,
        branches: branches,
      ),
    ),
  );
}

class MessagesPage extends StatefulWidget {
  final String userRole;
  final String userName;
  final String branch;
  final String? section;
  final List<String>? branches;

  const MessagesPage({
    super.key,
    required this.userRole,
    required this.userName,
    required this.branch,
    this.section,
    this.branches,
  });

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  List<String> _branches = [];
  String? _composeBranch;
  Stream<List<InboxMessage>>? _inboxStream;
  late final Stream<List<Announcement>> _sentStream;
  StreamSubscription<List<String>>? _branchesSubscription;

  String get _userKey => MessagingService.userKey(
        role: widget.userRole,
        name: widget.userName,
        branch: widget.branch,
      );

  bool get _canSend =>
      widget.userRole == 'director' ||
      widget.userRole == 'supervisor' ||
      widget.userRole == 'teacher';

  bool get _isDirector => widget.userRole == 'director';

  @override
  void initState() {
    super.initState();
    final tabCount = _isDirector ? 1 : (_canSend ? 2 : 1);
    _tabs = TabController(length: tabCount, vsync: this);
    if (!_isDirector) {
      _inboxStream = MessagingService.watchInbox(
        userKey: _userKey,
        role: widget.userRole,
        branch: widget.branch,
        section: widget.section,
      );
    }
    _sentStream = MessagingService.watchSent(
      role: widget.userRole,
      senderName: widget.userName,
    );
    _loadBranches();
    if (widget.userRole == 'director') {
      _branchesSubscription = watchBranches().listen((branches) {
        if (!mounted) return;
        setState(() {
          _branches = branches;
          if (_composeBranch == null || !_branches.contains(_composeBranch)) {
            _composeBranch = _branches.isNotEmpty ? _branches.first : null;
          }
        });
      });
    }
  }

  Future<void> _loadBranches() async {
    if (widget.branches != null && widget.branches!.isNotEmpty) {
      _branches = widget.branches!;
      _composeBranch = _branches.first;
      return;
    }
    if (widget.userRole == 'director') {
      final list = await fetchBranchesData(forceRefresh: true);
      if (!mounted) return;
      setState(() {
        _branches = list;
        if (_branches.isNotEmpty) _composeBranch = _branches.first;
      });
    } else if (widget.branch.isNotEmpty) {
      _branches = [widget.branch];
      _composeBranch = widget.branch;
    }
  }

  @override
  void dispose() {
    _branchesSubscription?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('الرسائل'),
          backgroundColor: AppColors.primaryDark,
          foregroundColor: Colors.white,
          bottom: _canSend && !_isDirector
              ? TabBar(
                  controller: _tabs,
                  indicatorColor: Colors.white,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white70,
                  tabs: const [
                    Tab(text: 'الوارد'),
                    Tab(text: 'إرسال'),
                  ],
                )
              : null,
        ),
        body: _isDirector
            ? _ComposeTab(
                userRole: widget.userRole,
                userName: widget.userName,
                branch: widget.branch,
                section: widget.section,
                branches: _branches,
                selectedBranch: _composeBranch,
                sentStream: _sentStream,
                onBranchChanged: (b) => setState(() => _composeBranch = b),
              )
            : _canSend
                ? TabBarView(
                    controller: _tabs,
                    children: [
                      _InboxTab(
                        inboxStream: _inboxStream!,
                        userKey: _userKey,
                      ),
                      _ComposeTab(
                        userRole: widget.userRole,
                        userName: widget.userName,
                        branch: widget.branch,
                        section: widget.section,
                        branches: _branches,
                        selectedBranch: _composeBranch,
                        sentStream: _sentStream,
                        onBranchChanged: (b) => setState(() => _composeBranch = b),
                      ),
                    ],
                  )
                : _InboxTab(
                    inboxStream: _inboxStream!,
                    userKey: _userKey,
                  ),
      ),
    );
  }
}

class _InboxTab extends StatelessWidget {
  final Stream<List<InboxMessage>> inboxStream;
  final String userKey;

  const _InboxTab({
    required this.inboxStream,
    required this.userKey,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<InboxMessage>>(
      stream: inboxStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'تعذر تحميل الرسائل.\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final messages = snapshot.data ?? [];
        if (messages.isEmpty) {
          return const Center(
            child: Text(
              'لا توجد رسائل',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 16,
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: messages.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = messages[index];
            return _MessageCard(
              message: item.announcement,
              isUnread: item.isUnread,
              onTap: () => _openDetail(context, item),
              onDelete: () => _confirmDelete(context, item),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, InboxMessage item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الرسالة'),
        content: const Text(
          'ستُزال هذه الرسالة من صندوق واردك فقط ولن تظهر لك مجدداً.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await MessagingService.hideFromInbox(
      announcementId: item.announcement.id,
      userKey: userKey,
    );
    if (context.mounted) {
      showToast('تم حذف الرسالة من الوارد');
    }
  }

  void _openDetail(BuildContext context, InboxMessage item) async {
    if (item.isUnread) {
      await MessagingService.markRead(
        announcementId: item.announcement.id,
        userKey: userKey,
      );
    }
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _MessageDetailSheet(
        message: item.announcement,
        onDelete: () async {
          Navigator.pop(ctx);
          await MessagingService.hideFromInbox(
            announcementId: item.announcement.id,
            userKey: userKey,
          );
          if (context.mounted) showToast('تم حذف الرسالة من الوارد');
        },
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  final Announcement message;
  final bool isUnread;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _MessageCard({
    required this.message,
    required this.isUnread,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('yyyy/MM/dd HH:mm').format(message.createdAt);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isUnread
                  ? AppColors.primary.withValues(alpha: 0.4)
                  : Colors.grey.shade200,
              width: isUnread ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.mail_outline,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            message.title,
                            style: TextStyle(
                              fontWeight:
                                  isUnread ? FontWeight.bold : FontWeight.w600,
                              fontSize: 16,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        if (isUnread)
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'من: ${message.senderName}',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      message.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      dateStr,
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'حذف من الوارد',
                icon: Icon(Icons.delete_outline, color: Colors.grey.shade500),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageDetailSheet extends StatelessWidget {
  final Announcement message;
  final VoidCallback onDelete;

  const _MessageDetailSheet({
    required this.message,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('yyyy/MM/dd — HH:mm').format(message.createdAt);

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.9,
        builder: (_, controller) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: ListView(
            controller: controller,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                message.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 12),
              _metaRow(Icons.person_outline, 'المرسل', message.senderName),
              _metaRow(Icons.schedule, 'التاريخ', dateStr),
              _metaRow(Icons.group_outlined, 'المستهدفون', message.audienceLabel),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              Text(
                message.body,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.7,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text(
                  'حذف من صندوق الوارد',
                  style: TextStyle(color: Colors.red),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red.shade200),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _ComposeTab extends StatefulWidget {
  final String userRole;
  final String userName;
  final String branch;
  final String? section;
  final List<String> branches;
  final String? selectedBranch;
  final Stream<List<Announcement>> sentStream;
  final ValueChanged<String?> onBranchChanged;

  const _ComposeTab({
    required this.userRole,
    required this.userName,
    required this.branch,
    this.section,
    required this.branches,
    required this.selectedBranch,
    required this.sentStream,
    required this.onBranchChanged,
  });

  @override
  State<_ComposeTab> createState() => _ComposeTabState();
}

class _ComposeTabState extends State<_ComposeTab> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  String? _selectedTarget;
  bool _sending = false;

  List<MessageTargetOption> get _targets =>
      MessagingService.targetsForRole(widget.userRole);

  @override
  void initState() {
    super.initState();
    if (_targets.isNotEmpty) _selectedTarget = _targets.first.id;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    if (title.isEmpty || body.isEmpty) {
      showToast('أدخل العنوان ونص الرسالة');
      return;
    }
    if (_selectedTarget == null) {
      showToast('اختر المستلمين');
      return;
    }

    final option = _targets.firstWhere((t) => t.id == _selectedTarget);
    if (option.needsBranch &&
        (widget.selectedBranch == null || widget.selectedBranch!.isEmpty)) {
      showToast('اختر الفرع');
      return;
    }
    if (widget.userRole == 'teacher' &&
        (widget.section == null || widget.section!.isEmpty)) {
      showToast('تعذر تحديد الحلقة');
      return;
    }

    setState(() => _sending = true);
    try {
      await MessagingService.sendAnnouncement(
        senderRole: widget.userRole,
        senderName: widget.userName,
        senderBranch: widget.userRole == 'director' ? 'all' : widget.branch,
        targetId: _selectedTarget!,
        title: title,
        body: body,
        userSection: widget.section,
        selectedBranch: widget.selectedBranch,
      );
      _titleController.clear();
      _bodyController.clear();
      showToast('تم إرسال الرسالة');
    } catch (e) {
      showToast('خطأ: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedOption = _targets.cast<MessageTargetOption?>().firstWhere(
          (t) => t?.id == _selectedTarget,
          orElse: () => null,
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.12),
                  AppColors.primary.withValues(alpha: 0.04),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.campaign_outlined, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'تُحفظ الرسائل لمدة شهرين ثم تُحذف تلقائيًا من النظام',
                    style: TextStyle(
                      color: Colors.grey.shade800,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'المستلمون',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _targets.map((target) {
              final selected = _selectedTarget == target.id;
              return FilterChip(
                label: Text(target.label),
                selected: selected,
                onSelected: (_) => setState(() => _selectedTarget = target.id),
                selectedColor: AppColors.primary,
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppColors.primaryDark,
                  fontWeight: FontWeight.w600,
                ),
              );
            }).toList(),
          ),
          if (selectedOption?.needsBranch == true && widget.branches.isNotEmpty) ...[
            const SizedBox(height: 16),
            ResponsiveDropdownField<String>(
              value: widget.branches.contains(widget.selectedBranch)
                  ? widget.selectedBranch
                  : widget.branches.first,
              decoration: InputDecoration(
                labelText: 'الفرع',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              items: widget.branches
                  .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                  .toList(),
              onChanged: widget.onBranchChanged,
            ),
          ],
          const SizedBox(height: 20),
          TextField(
            controller: _titleController,
            textAlign: TextAlign.right,
            decoration: InputDecoration(
              labelText: 'عنوان الرسالة',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _bodyController,
            textAlign: TextAlign.right,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: 'نص الرسالة',
              filled: true,
              fillColor: Colors.white,
              alignLabelWithHint: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(_sending ? 'جاري الإرسال...' : 'إرسال الرسالة'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SentHistorySection(
            sentStream: widget.sentStream,
            senderRole: widget.userRole,
            senderName: widget.userName,
          ),
        ],
      ),
    );
  }
}

class _SentHistorySection extends StatelessWidget {
  final Stream<List<Announcement>> sentStream;
  final String senderRole;
  final String senderName;

  const _SentHistorySection({
    required this.sentStream,
    required this.senderRole,
    required this.senderName,
  });

  Future<void> _confirmDelete(BuildContext context, Announcement message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الرسالة'),
        content: const Text(
          'سيتم حذف هذه الرسالة لجميع المستلمين ولن تظهر في صناديق واردهم.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await MessagingService.deleteSentAnnouncement(
        announcementId: message.id,
        senderRole: senderRole,
        senderName: senderName,
      );
      if (context.mounted) showToast('تم حذف الرسالة');
    } catch (e) {
      if (context.mounted) showToast('خطأ: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'رسائلي المرسلة',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<Announcement>>(
          stream: sentStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(
                'تعذر تحميل الرسائل المرسلة',
                style: TextStyle(color: Colors.grey.shade600),
              );
            }

            final sent = snapshot.data ?? [];
            if (sent.isEmpty) {
              return Text(
                'لم ترسل رسائل بعد',
                style: TextStyle(color: Colors.grey.shade600),
              );
            }
            return Column(
              children: sent
                  .take(20)
                  .map(
                    (m) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        tileColor: Colors.white,
                        leading: const Icon(
                          Icons.outgoing_mail,
                          color: AppColors.primary,
                        ),
                        title: Text(
                          m.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(m.audienceLabel),
                        trailing: IconButton(
                          tooltip: 'حذف الرسالة',
                          icon: Icon(
                            Icons.delete_outline,
                            color: Colors.red.shade400,
                          ),
                          onPressed: () => _confirmDelete(context, m),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

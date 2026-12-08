import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/combine.dart';
import '../../core/data/admin_repository.dart';
import '../../core/page.dart';
import '../../core/stream_cubit.dart';
import 'resolve_complaint_dialog.dart';

class ComplaintsData {
  const ComplaintsData({required this.complaints, required this.names});

  final List<Complaint> complaints;
  final Map<String, String> names; // uid -> name
}

/// Complaints with a photo, raised by customers on a past order. Nothing is
/// charged or refunded until an admin resolves one (getUploadSignature's
/// 'complaint' kind and raiseComplaint already write these).
class ComplaintsPage extends StatelessWidget {
  const ComplaintsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = getIt<AdminRepository>();
    return BlocProvider(
      create: (_) => StreamCubit<ComplaintsData>(
        () => combine2(repo.openComplaints(), repo.customers(), (c, u) => ComplaintsData(complaints: c, names: {for (final x in u) x.uid: x.name})),
      ),
      child: AdminPage(
        title: 'Complaints',
        subtitle: 'Raised by customers with a photo. No refund until you resolve one.',
        child: LoadableBuilder<ComplaintsData>(
          builder: (context, data) => data.complaints.isEmpty
              ? const Center(child: Text('No open complaints.'))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: data.complaints.length,
                  itemBuilder: (_, i) => _ComplaintCard(complaint: data.complaints[i], customerName: data.names[data.complaints[i].uid] ?? 'Unknown'),
                ),
        ),
      ),
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  const _ComplaintCard({required this.complaint, required this.customerName});

  final Complaint complaint;
  final String customerName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = complaint.id.length >= 10 ? complaint.id.substring(0, 10) : complaint.id;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$customerName — ${formatIsoDate(date)}', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(complaint.description),
            if (complaint.photoUrl != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(complaint.photoUrl!, height: 160, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
              ),
            ],
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => ResolveComplaintDialog(complaint: complaint, customerName: customerName),
              ),
              icon: const Icon(Icons.task_alt),
              label: const Text('Resolve'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:sajha_app/models/job_model.dart';
import 'package:sajha_app/features/marketplace/widgets/sajha_detail_sections.dart';

/// Example using the earlier SaJHa JobModel. Adapt the file path/class name
/// and preserve any current employer contact actions from the latest branch.
class JobDetailPage extends StatelessWidget {
  const JobDetailPage({super.key, required this.job});
  final JobModel job;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final posted = '${job.postedAt.year}-${job.postedAt.month.toString().padLeft(2, '0')}-${job.postedAt.day.toString().padLeft(2, '0')}';
    final closing = job.closingDate == null
        ? 'Not specified'
        : '${job.closingDate!.year}-${job.closingDate!.month.toString().padLeft(2, '0')}-${job.closingDate!.day.toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(title: const Text('Job details')),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (job.companyLogoUrl?.trim().isNotEmpty == true) ...[
                    Align(alignment: Alignment.centerLeft,
                      child: ClipRRect(borderRadius: BorderRadius.circular(12),
                        child: Image.network(job.companyLogoUrl!, width: 72, height: 72, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.business_outlined, size: 64)))),
                    const SizedBox(height: 12),
                  ],
                  Text(job.title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(job.company, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 6),
                  Text(job.salaryDisplay, style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 20),
                  SajhaDetailsTable(title: 'Job information', icon: Icons.work_outline, fields: [
                    SajhaDetailField('Company', job.company),
                    SajhaDetailField('Job type', job.jobType.label),
                    SajhaDetailField('Salary', job.salaryDisplay),
                    SajhaDetailField('Posted', posted),
                    SajhaDetailField('Closing date', closing),
                    SajhaDetailField('Work mode', job.isRemote ? 'Remote' : 'On site / hybrid'),
                  ]),
                  const SizedBox(height: 12),
                  SajhaDescriptionCard(description: job.description),
                  if (job.requirements.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SajhaDetailsTable(title: 'Requirements', icon: Icons.fact_check_outlined, fields: [
                      SajhaDetailField('Qualifications', job.requirements.join('\n• ')),
                    ]),
                  ],
                  const SizedBox(height: 12),
                  SajhaLocationCard(location: job.location, remote: job.isRemote),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

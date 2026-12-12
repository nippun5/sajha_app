import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:sajha_app/models/room_model.dart';
import 'package:sajha_app/features/marketplace/widgets/sajha_detail_sections.dart';

/// Example using an earlier SaJHa RoomModel. Merge into your newest detail
/// screen rather than replacing if routes/actions have changed on main.
class RoomDetailPage extends StatelessWidget {
  const RoomDetailPage({super.key, required this.room});
  final RoomModel room;

  Future<void> _contact(BuildContext context, String scheme) async {
    final number = room.ownerPhone.trim();
    if (number.isEmpty) return;
    try {
      final result = await launchUrl(Uri(scheme: scheme, path: number), mode: LaunchMode.externalApplication);
      if (!result && context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open the phone app.')));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open the phone app.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Room details')),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: room.imageUrl == null || room.imageUrl!.trim().isEmpty
                          ? Container(color: theme.colorScheme.surfaceContainerHighest,
                              child: const Icon(Icons.bed_outlined, size: 55))
                          : Image.network(room.imageUrl!, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(color: theme.colorScheme.surfaceContainerHighest,
                                  child: const Icon(Icons.image_not_supported_outlined, size: 50))),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(room.title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text('\$${room.weeklyRent.toStringAsFixed(0)} / week',
                      style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 20),
                  SajhaDetailsTable(title: 'Room information', icon: Icons.home_work_outlined, fields: [
                    SajhaDetailField('Bedrooms', '${room.bedrooms}'),
                    SajhaDetailField('Bathrooms', '${room.bathrooms}'),
                    SajhaDetailField('Furnishing', room.furnished ? 'Furnished' : 'Unfurnished'),
                    SajhaDetailField('Bills included', room.billsIncluded ? 'Yes' : 'No'),
                    SajhaDetailField('Available from', '${room.availableFrom.year}-${room.availableFrom.month.toString().padLeft(2, '0')}-${room.availableFrom.day.toString().padLeft(2, '0')}'),
                    SajhaDetailField('Preference', room.preferredGender),
                  ]),
                  const SizedBox(height: 12),
                  SajhaDescriptionCard(description: room.description),
                  if (room.amenities.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SajhaDetailsTable(title: 'Amenities', icon: Icons.check_circle_outline, fields: [
                      SajhaDetailField('Included', room.amenities.join(' · ')),
                    ]),
                  ],
                  const SizedBox(height: 12),
                  SajhaLocationCard(location: room.locationDisplay),
                  const SizedBox(height: 12),
                  SajhaDetailsTable(title: 'Contact', icon: Icons.person_outline, fields: [
                    SajhaDetailField('Owner', room.ownerName),
                    SajhaDetailField('Phone', room.ownerPhone),
                  ]),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    OutlinedButton.icon(onPressed: () => _contact(context, 'tel'), icon: const Icon(Icons.phone_outlined), label: const Text('Call')),
                    FilledButton.icon(onPressed: () => _contact(context, 'sms'), icon: const Icon(Icons.sms_outlined), label: const Text('Text owner')),
                  ]),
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

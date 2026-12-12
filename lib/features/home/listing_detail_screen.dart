import 'package:flutter/material.dart';
import 'package:sajha_app/models/listing_model.dart';
import 'package:sajha_app/features/marketplace/widgets/sajha_detail_sections.dart';

/// Product-detail example adapted from the screen provided in this chat.
/// If your updated main branch moves the widget, adjust the shared import.
class ListingDetailScreen extends StatelessWidget {
  const ListingDetailScreen({super.key, required this.listing});
  final ListingModel listing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Product details')),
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
                      child: Image.network(
                        listing.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Icon(Icons.image_not_supported_outlined, size: 50),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(listing.title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(listing.price, style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 20),
                  SajhaDetailsTable(title: 'Product information', icon: Icons.inventory_2_outlined, fields: [
                    SajhaDetailField('Category', listing.category),
                    SajhaDetailField('Price', listing.price),
                  ]),
                  const SizedBox(height: 12),
                  SajhaDescriptionCard(description: listing.description),
                  const SizedBox(height: 12),
                  SajhaLocationCard(location: listing.location),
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

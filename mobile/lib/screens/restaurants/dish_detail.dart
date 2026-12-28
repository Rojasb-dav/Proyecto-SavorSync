import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/utils/image_url.dart';
import '../../models/menu_item_model.dart';

class DishDetail extends StatelessWidget {
  const DishDetail({super.key, required this.item});
  final MenuItemModel item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final photo = item.imageUrl ?? '';
    return SafeArea(
        child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (photo.isNotEmpty)
                    ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: CachedNetworkImage(
                            imageUrl: displayImage(photo, 640),
                            height: 220,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) =>
                                const Center(child: Icon(Icons.restaurant)))),
                  const SizedBox(height: 16),
                  Text(item.name, style: text.headlineSmall),
                  Text(item.category, style: text.labelLarge),
                  const SizedBox(height: 8),
                  Text(item.description.isEmpty
                      ? 'El restaurante no ha agregado una descripción.'
                      : item.description),
                  const SizedBox(height: 12),
                  Text(
                      NumberFormat.currency(
                              locale: 'es_CO', symbol: r'$', decimalDigits: 0)
                          .format(item.price),
                      style: text.titleLarge),
                  const SizedBox(height: 8),
                  Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cerrar'))),
                ])));
  }
}

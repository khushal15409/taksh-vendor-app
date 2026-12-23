import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Product picture on an order card; a parcel icon when there is none or it cannot be loaded.
class OrderThumb extends StatelessWidget {
  const OrderThumb({super.key, this.url, this.size = 52});
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final empty = Container(
      color: const Color(0xFFF1F5F9),
      child: Icon(Icons.inventory_2_outlined, size: size * 0.45, color: const Color(0xFF94A3B8)),
    );
    final u = url?.trim() ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: size,
        height: size,
        child: u.isEmpty
            ? empty
            : CachedNetworkImage(imageUrl: u, fit: BoxFit.cover, placeholder: (_, __) => empty, errorWidget: (_, __, ___) => empty),
      ),
    );
  }
}

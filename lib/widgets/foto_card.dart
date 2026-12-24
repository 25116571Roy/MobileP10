import 'dart:io';

import 'package:flutter/material.dart';

import '../models/foto_dokumentasi.dart';

/// Kartu satu foto pada galeri dokumentasi.
class FotoCard extends StatelessWidget {
  const FotoCard({
    super.key,
    required this.foto,
    required this.onTap,
    this.onLongPress,
    this.terpilih = false,
  });

  final FotoDokumentasi foto;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool terpilih;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: terpilih
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 3,
              ),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(foto.pathFoto),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Icon(Icons.broken_image, size: 40),
                      );
                    },
                  ),
                  if (terpilih) ...[
                    Container(color: Colors.black26),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Icon(
                        Icons.check_circle,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                foto.judul,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

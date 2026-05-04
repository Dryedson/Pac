/// Implementação de CorsImage para plataformas nativas (mobile/desktop).
/// Usa Image.network padrão — CORS não se aplica em apps nativos.
library;

import 'package:flutter/material.dart';

/// Constrói uma imagem de rede compatível com a plataforma atual.
/// No mobile/desktop, usa Image.network padrão (sem restrições CORS).
Widget buildCorsImage({
  required String url,
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  Widget? placeholder,
  Widget? errorWidget,
}) {
  return Image.network(
    url,
    width: width,
    height: height,
    fit: fit,
    loadingBuilder: (context, child, loadingProgress) {
      if (loadingProgress == null) return child;
      return placeholder ??
          const Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          );
    },
    errorBuilder: (context, error, stackTrace) {
      return errorWidget ??
          const Center(
            child: Icon(Icons.broken_image, color: Colors.grey),
          );
    },
  );
}

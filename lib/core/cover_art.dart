import 'package:flutter/material.dart';

import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/services/api_client.dart';

/// Single source of truth for resolving local bundled manga covers and
/// rendering network covers (including relative `/api/...` paths) with fallback.
class CoverArt {
  CoverArt._();

  static const String soloLeveling = 'lib/assets/Images/23604.jpg';
  static const String jujutsuKaisen = 'lib/assets/Images/jjk.jpg';
  static const String onePiece = 'lib/assets/Images/op.jpg';
  static const String chainsawMan = 'lib/assets/Images/cm.jpg';
  static const String dandadan = 'lib/assets/Images/dan.jpg';
  static const String blueLock = 'lib/assets/Images/bl.jpg';

  /// Converts a backend `coverImageUrl` (either full URL or `/api/...` path)
  /// into an absolute network URL, or returns `null` if unavailable.
  static String? resolveNetworkUrl(String? imageUrl) {
    final trimmed = imageUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '${ApiClient.baseUrl}$trimmed';
    }
    return null;
  }

  static String resolveLocalAsset(String title) {
    final normalized = title.toLowerCase().trim();
    if (normalized.contains('jujutsu')) return jujutsuKaisen;
    if (normalized.contains('one piece')) return onePiece;
    if (normalized.contains('chainsaw')) return chainsawMan;
    if (normalized.contains('dandadan')) return dandadan;
    if (normalized.contains('blue lock')) return blueLock;
    if (normalized.contains('solo')) return soloLeveling;
    if (normalized.contains('kaiju')) return jujutsuKaisen;
    if (normalized.contains('spy')) return dandadan;
    if (normalized.contains('hero')) return onePiece;
    if (normalized.contains('demon')) return chainsawMan;
    if (normalized.contains('clover')) return blueLock;
    if (normalized.contains('tokyo')) return soloLeveling;
    return soloLeveling;
  }
}

class MangaCoverImage extends StatelessWidget {
  const MangaCoverImage({
    super.key,
    required this.title,
    this.imageUrl,
    this.fit = BoxFit.cover,
    this.preferPlaceholderOnError = false,
  });

  final String title;
  final String? imageUrl;
  final BoxFit fit;
  final bool preferPlaceholderOnError;

  @override
  Widget build(BuildContext context) {
    final networkUrl = CoverArt.resolveNetworkUrl(imageUrl);
    final localAsset = CoverArt.resolveLocalAsset(title);

    if (networkUrl != null) {
      return Image.network(
        networkUrl,
        fit: fit,
        errorBuilder: (_, _, _) => preferPlaceholderOnError
            ? _placeholder()
            : _localImage(localAsset),
      );
    }

    return preferPlaceholderOnError ? _placeholder() : _localImage(localAsset);
  }

  Widget _localImage(String assetPath) {
    return Image.asset(
      assetPath,
      fit: fit,
      errorBuilder: (_, _, _) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.surfaceElevated,
      alignment: Alignment.center,
      child: const Icon(
        Icons.menu_book_rounded,
        color: AppColors.textMuted,
        size: 28,
      ),
    );
  }
}

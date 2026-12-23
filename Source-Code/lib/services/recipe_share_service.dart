import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Thin gateway over the platform share sheet and system clipboard so recipe
/// sharing can be replaced with a fake in tests.
abstract interface class RecipeShareGateway {
  Future<ShareResult> shareText({
    required String text,
    required String subject,
    Rect? sharePositionOrigin,
  });

  Future<void> copyText(String text);
}

/// Production gateway: `share_plus` for the native share sheet and Flutter's
/// [Clipboard] for copying plain text. Everything happens on-device.
class PlatformRecipeShareGateway implements RecipeShareGateway {
  const PlatformRecipeShareGateway();

  @override
  Future<ShareResult> shareText({
    required String text,
    required String subject,
    Rect? sharePositionOrigin,
  }) {
    return SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: subject,
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  @override
  Future<void> copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }
}

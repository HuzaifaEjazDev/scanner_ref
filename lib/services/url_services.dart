import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sign_docs/services/app_urls.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class UrlLauncherService {
  /// Launch a URL in the default browser
  Future<bool> launchURL(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        debugPrint('Could not launch $url');
        return false;
      }
    } catch (e) {
      debugPrint('Error launching URL: $e');
      return false;
    }
  }

  /// Open email client with pre-filled email
  Future<void> launchMailto() async {
    if (!await launchUrl(
      Uri.parse("mailto:techrozsolutions.co@gmail.com"),
      mode: LaunchMode.externalApplication,
    )) {
      throw Exception('Could not launch mailto:techrozsolutions.co@gmail.com');
    }
  }

  /// Open the app store page for rating
  Future<bool> openAppStore() async {
    final String appStoreUrl =
        Platform.isIOS ? AppUrls.appStoreUrl : AppUrls.playStoreUrl;

    return await launchURL(appStoreUrl);
  }

  /// Share the app with others
  Future<void> shareApp() async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          sharePositionOrigin: Rect.fromLTWH(10, 10, 100, 100),
          text:
              '${AppUrls.shareAppMessage}\n\nAppStore: ${AppUrls.appStoreUrl}\n\nPlayStore: ${AppUrls.playStoreUrl}',
        ),
      );
    } catch (e) {
      debugPrint('Error sharing app: $e');
    }
  }
}

import 'package:flutter/services.dart' show appFlavor;
import 'package:package_info_plus/package_info_plus.dart';

String formatVersionLabel({
  required String version,
  required String buildNumber,
  String? flavor,
}) {
  final base = 'Version $version ($buildNumber)';
  return (flavor == null || flavor.isEmpty) ? base : '$base \u00b7 $flavor';
}

Future<String> loadVersionLabel() async {
  final info = await PackageInfo.fromPlatform();
  return formatVersionLabel(
    version: info.version,
    buildNumber: info.buildNumber,
    flavor: appFlavor,
  );
}

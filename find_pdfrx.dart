import 'dart:io';
import 'package:package_config/package_config.dart';

void main() async {
  var config = await findPackageConfig(Directory.current);
  var pdfrx = config?.packages.firstWhere((p) => p.name == 'pdfrx');
  if (pdfrx != null) {
    print(pdfrx.root.toFilePath());
  }
}

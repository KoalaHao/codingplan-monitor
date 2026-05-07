import 'package:path_provider/path_provider.dart';
import 'dart:io';

void main() async {
  final d = await getApplicationSupportDirectory();
  print('getApplicationSupportDirectory: ${d.path}');
  exit(0);
}

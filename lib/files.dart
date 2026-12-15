import 'package:flutter/services.dart';

// Android's own "Save as" / "Open" screens (Storage Access Framework),
// reached through MainActivity.kt, so no plugin is needed.
const _files = MethodChannel('pumplex/files');

/// Lets the user pick where to save. False if they backed out.
Future<bool> saveTextFile({
  required String name,
  required String mime,
  required String content,
}) async =>
    await _files.invokeMethod<bool>('saveText', {
      'name': name,
      'mime': mime,
      'content': content,
    }) ??
    false;

/// Lets the user pick a file and returns its text. Null if they backed out.
Future<String?> openTextFile() => _files.invokeMethod<String>('openText');

/// Opens an https page in the browser or a mailto address in the email app.
/// False if no app can open it. Not blocked by a file screen that is open.
Future<bool> openLink(String url) async =>
    await _files.invokeMethod<bool>('openLink', {'url': url}) ?? false;

/// The version name of the build (for example "1.0.2").
Future<String> appVersion() async =>
    await _files.invokeMethod<String>('appVersion') ?? '';

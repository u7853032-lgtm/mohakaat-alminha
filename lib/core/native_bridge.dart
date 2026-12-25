import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('org.mohakaat.alminha/native');

  static Future<String?> startRecording(String fileName) async {
    try {
      final path = await _channel.invokeMethod<String>('startRecording', {'fileName': fileName});
      return path;
    } on PlatformException {
      rethrow;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<String?> stopRecording() async {
    try {
      return await _channel.invokeMethod<String>('stopRecording');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<bool> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    try {
      final res = await _channel.invokeMethod<bool>('showNotification', {
        'id': id,
        'title': title,
        'body': body,
      });
      return res ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

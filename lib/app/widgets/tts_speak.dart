import 'package:flutter/material.dart';

import '../../core/tts/tts_service.dart';
import '../strings.dart';

/// 播报单词/例句；引擎不支持该语言时（TtsService 返回 false）
/// 用 SnackBar 提示安装语音包，而不是无声或用中文音误读。
Future<void> speakTts(
  BuildContext context,
  TtsService tts,
  String text, {
  required String language,
}) async {
  final ok = await tts.speak(text, language: language);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppStrings.of(context).ttsNoVoice)));
  }
}

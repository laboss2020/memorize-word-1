/// 系统 TTS 封装：语言映射、失败降级（无语音包时静默失败并回调）。
library;

import 'package:flutter_tts/flutter_tts.dart';

/// 学习语言 → TTS 语言代码。
const ttsLanguageCodes = {'en': 'en-US', 'ja': 'ja-JP'};

class TtsService {
  TtsService({FlutterTts? engine}) : _engine = engine ?? FlutterTts();

  final FlutterTts _engine;
  bool _initialized = false;
  String? _lastLang;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    await _engine.setSharedInstance(true);
    await _engine.setSpeechRate(0.45); // 稍慢，便于跟读（只需设置一次）
    // Android：每条播报前先垫一段静音（playSilentUtterance），
    // 让引擎音频轨道先完成冷启动，消除正文开头的“啪”声爆音。
    try {
      await _engine.setSilence(50);
    } catch (_) {
      // iOS 等平台无此 API：忽略。
    }
    _initialized = true;
  }

  /// 播报单词/例句。语言不支持时返回 false（UI 可提示安装语音包）。
  Future<bool> speak(String text, {required String language}) async {
    await _ensureInit();
    final code = ttsLanguageCodes[language] ?? language;
    try {
      if (code != _lastLang) {
        final available = await _engine.isLanguageAvailable(code);
        if (available != true) return false;
        await _engine.setLanguage(code);
        _lastLang = code;
      }
      await _engine.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _engine.stop();
    } catch (_) {}
  }
}

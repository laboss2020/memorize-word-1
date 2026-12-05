/// 系统 TTS 封装：语言映射、失败降级（无语音包时静默失败并回调）。
library;

import 'dart:async';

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
    _initialized = true;
    await _engine.setSharedInstance(true);
    await _engine.setSpeechRate(0.45); // 稍慢，便于跟读（只需设置一次）
    // 预热：播一条空白 utterance 唤醒引擎音频轨道。轨道冷启动的
    // 开头爆音落在预热上（空白无声），之后正式播报不再有“啪”声。
    // 不用 setSilence/playSilentUtterance：WSA 等简化引擎不回调
    // 静音段完成事件，会把排在后面的正文 utterance 卡成无声。
    unawaited(_engine.speak(' ').catchError((_) {}));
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

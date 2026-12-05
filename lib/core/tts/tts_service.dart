/// 系统 TTS 封装：语言映射、失败降级（无语音包时静默失败并回调）。
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// 学习语言/释义语言 → TTS 语言代码。
const ttsLanguageCodes = {'en': 'en-US', 'ja': 'ja-JP', 'zh': 'zh-CN'};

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
  }

  /// 播报单词/例句。语言不支持时返回 false（UI 可提示安装语音包）。
  ///
  /// 不以 isLanguageAvailable 作为前置门槛：部分简化引擎（小米 mibrain、
  /// WSA Latte）对可用性查询返回不准确，实际合成可用却报 false，直接
  /// 返回会导致完全无声。改为始终尝试 setLanguage + speak，按 speak
  /// 结果判定成败。
  Future<bool> speak(String text, {required String language}) async {
    await _ensureInit();
    final code = ttsLanguageCodes[language] ?? language;
    try {
      if (code != _lastLang) {
        // setLanguage 返回 0 = 引擎不支持该语言（如小爱引擎仅带中文语音）。
        // 此时必须中止：继续 speak 会被引擎用默认中文音读出来。
        final set = await _engine.setLanguage(code);
        if (set is num && set == 0) {
          _lastLang = null;
          return false;
        }
        _lastLang = code;
      }
      // 注：WSA 的 TTS 引擎每次 utterance 都新建 AudioTrack，冷启动
      // 头部有“啪”爆音。已验证垫空白 utterance / setSilence 均无效
      // （引擎为每条 utterance 单开轨道），爆音属引擎/系统层行为，
      // 应用层无法消除；真机（Google TTS）无此问题。
      final result = await _engine.speak(text);
      if (result is num && result == 0) {
        // 引擎明确报错（如无对应语音包）：记录便于真机排查。
        debugPrint('TTS speak failed: lang=$code');
        return false;
      }
      return true;
    } catch (e) {
      debugPrint('TTS error: $e');
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _engine.stop();
    } catch (_) {}
  }
}

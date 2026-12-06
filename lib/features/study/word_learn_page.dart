import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/widgets/tts_speak.dart';
import '../../core/tts/tts_service.dart';
import '../../core/utils/pos_labels.dart';
import '../../core/utils/word_content.dart';
import '../word_detail/tappable_example_text.dart';

/// 单词学习页：词条卡（发音/读音/词性/释义/例句点词查词）。
/// 已学单词列表点词进入；纯浏览学习，不出题不计分。
class WordLearnPage extends ConsumerStatefulWidget {
  const WordLearnPage({super.key, required this.wordId});

  final String wordId;

  @override
  ConsumerState<WordLearnPage> createState() => _WordLearnPageState();
}

class _WordLearnPageState extends ConsumerState<WordLearnPage> {
  final _tts = TtsService();

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final word = ref.watch(wordProvider(widget.wordId)).value;
    if (word == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final settings = ref.watch(settingsProvider).value;
    final glossMode = settings?.glossMode ?? 'zh';
    final heads = ref.watch(knownHeadProvider(word.language)).value;
    final s = AppStrings.of(context);
    final meanings = selectMeanings(
      word.meanings,
      glossMode: glossMode,
      learningLang: word.language,
    );
    final examples = parseExamples(word.examples);

    return Scaffold(
      appBar: AppBar(title: Text(s.learnTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(word.headword,
                    style: Theme.of(context).textTheme.headlineMedium),
              ),
              IconButton(
                icon: const Icon(Icons.volume_up_outlined),
                onPressed: () => speakTts(
                    context, _tts, word.headword,
                    language: word.language),
              ),
            ],
          ),
          if (word.reading != null || word.phonetic != null) ...[
            const SizedBox(height: 4),
            Text(
              word.language == 'ja'
                  ? (word.reading ?? '')
                  : '/${word.phonetic ?? ''}/',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
          if (word.pos != null) ...[
            const SizedBox(height: 4),
            Text(posLabel(word.pos!, glossMode),
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(
                        color: Theme.of(context).colorScheme.outline)),
          ],
          const SizedBox(height: 16),
          for (final m in meanings)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text('• ${m.def}',
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.volume_up_outlined, size: 20),
                    onPressed: () =>
                        speakTts(context, _tts, m.def, language: m.lang),
                  ),
                ],
              ),
            ),
          if (examples.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(s.examples, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
          ],
          for (final e in examples)
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TappableExampleText(
                            text: e.text,
                            language: word.language,
                            glossMode: glossMode,
                            knownHeads: heads,
                          ),
                          for (final (lang, tr) in translationsForAll(e,
                              glossMode: glossMode,
                              learningLang: word.language)) ...[
                            const SizedBox(height: 4),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(tr,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.volume_up_outlined,
                                      size: 20),
                                  onPressed: () => speakTts(
                                      context, _tts, tr,
                                      language: lang),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.volume_up_outlined, size: 20),
                      onPressed: () => speakTts(
                          context, _tts, e.text,
                          language: word.language),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

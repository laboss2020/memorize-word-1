import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/widgets/tts_speak.dart';
import '../../core/fsrs/rating_mapper.dart' show StudyMode;
import '../../core/tts/tts_service.dart';
import '../study/choice_view.dart';
import '../study/session_controller.dart';

/// 考试页：单词选择题考试（待复习一览点词进入，经 startSingleReview 启动）。
/// 只承载 choice 模式；队列耗尽时自动接续其余到期卡，全部完成显示汇总。
class ExamPage extends ConsumerStatefulWidget {
  const ExamPage({super.key});

  @override
  ConsumerState<ExamPage> createState() => _ExamPageState();
}

class _ExamPageState extends ConsumerState<ExamPage> {
  final _tts = TtsService();

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  /// 退出考试：清内存会话态并返回上一页。
  Future<void> _exit() async {
    await ref.read(sessionControllerProvider.notifier).pauseAndExit();
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionControllerProvider);
    final notifier = ref.read(sessionControllerProvider.notifier);
    final settings = ref.watch(settingsProvider).value;
    final glossMode = settings?.glossMode ?? 'zh';
    final s = AppStrings.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exit();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: _exit,
          ),
          title: Text(
              '${s.examTitle} · ${s.langName(state.language)}'),
        ),
        body: switch (state.phase) {
          SessionPhase.loading =>
            const Center(child: CircularProgressIndicator()),
          SessionPhase.error => Center(
              child: Text(state.errorMessage ?? s.loadFailed),
            ),
          SessionPhase.finished => _ExamSummary(state: state),
          _ => switch (state.current?.item.mode) {
              StudyMode.choice => ChoiceView(
                  item: state.current!,
                  feedback: state.feedback,
                  glossMode: glossMode,
                  learningLang: state.language,
                  onPick: notifier.answerChoicePick,
                  onNext: notifier.next,
                  onSpeak: () => speakTts(context, _tts,
                      state.current!.word.headword,
                      language: state.language),
                ),
              _ => const Center(child: CircularProgressIndicator()),
            },
        },
      ),
    );
  }
}

/// 考试完成汇总：完成题数 + 首答正确率，点完成返回。
class _ExamSummary extends StatelessWidget {
  const _ExamSummary({required this.state});

  final StudySessionState state;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final accuracy = state.completedCount == 0
        ? 0
        : (state.correctCount * 100 / state.completedCount).round();
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.celebration_outlined,
              size: 72, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(
              state.completedCount == 0
                  ? s.noData
                  : s.completedN(state.completedCount),
              style: Theme.of(context).textTheme.headlineSmall),
          if (state.completedCount > 0) ...[
            const SizedBox(height: 8),
            Text(s.firstTryAccuracy(accuracy),
                style: Theme.of(context).textTheme.bodyLarge),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => context.pop(),
            child: Text(s.finishBtn),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../core/db/app_database.dart' show Word;
import '../../core/utils/pos_labels.dart';
import '../../core/utils/word_content.dart';
import 'session_controller.dart';

/// 选择题视图（学习会话与考试页共用）。
class ChoiceView extends StatelessWidget {
  const ChoiceView({
    super.key,
    required this.item,
    required this.feedback,
    required this.onPick,
    required this.onNext,
    required this.onSpeak,
    required this.glossMode,
    required this.learningLang,
  });

  final SessionItemState item;
  final ItemFeedback? feedback;
  final ValueChanged<Word> onPick;
  final VoidCallback onNext;
  final VoidCallback onSpeak;
  final String glossMode;
  final String learningLang;

  @override
  Widget build(BuildContext context) {
    final word = item.word;
    final isFeedback = feedback != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.of(context).pickMeaning,
              style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(word.headword,
                    style: Theme.of(context).textTheme.headlineMedium),
              ),
              IconButton.filledTonal(
                onPressed: onSpeak,
                icon: const Icon(Icons.volume_up),
              ),
            ],
          ),
          if (word.reading != null || word.phonetic != null) ...[
            const SizedBox(height: 4),
            Text(word.reading ?? '/${word.phonetic}/',
                style: Theme.of(context).textTheme.bodyLarge),
          ],
          if (word.pos != null)
            Text(posLabel(word.pos!, glossMode),
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(
                        color: Theme.of(context).colorScheme.outline)),
          const SizedBox(height: 24),
          for (final option in item.choiceOptions)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _OptionButton(
                option: option,
                glossMode: glossMode,
                learningLang: learningLang,
                markedWrong: item.wrongPickIds.contains(option.id),
                showCorrect: isFeedback && option.id == word.id,
                disabled: isFeedback || item.wrongPickIds.contains(option.id),
                onTap: () => onPick(option),
              ),
            ),
          if (feedback != null) ...[
            const SizedBox(height: 8),
            FeedbackCard(feedback: feedback!, onNext: onNext),
          ],
        ],
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.option,
    required this.glossMode,
    required this.learningLang,
    required this.markedWrong,
    required this.showCorrect,
    required this.disabled,
    required this.onTap,
  });

  final Word option;
  final String glossMode;
  final String learningLang;
  final bool markedWrong;
  final bool showCorrect;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Color? fill;
    Color? border;
    if (showCorrect) {
      fill = Colors.green.withValues(alpha: 0.15);
      border = Colors.green;
    } else if (markedWrong) {
      fill = scheme.errorContainer;
      border = scheme.error;
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: fill,
        side: border == null ? null : BorderSide(color: border, width: 2),
        disabledForegroundColor: scheme.onSurface,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      onPressed: disabled ? null : onTap,
      child: Text(
        meaningsLine(
          option.meanings,
          glossMode: glossMode,
          learningLang: learningLang,
        ),
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}

/// 共用反馈卡（选择题/听写/填空的答题反馈）。
class FeedbackCard extends StatelessWidget {
  const FeedbackCard({super.key, required this.feedback, required this.onNext});

  final ItemFeedback feedback;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      color: feedback.correct
          ? Colors.green.withValues(alpha: 0.12)
          : Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              feedback.correct
                  ? (feedback.repracticed ? s.repracticedCorrect : s.answerCorrect)
                  : s.correctAnswer(feedback.correctAnswer ?? '-'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: onNext, child: Text(s.nextQuestion)),
          ],
        ),
      ),
    );
  }
}

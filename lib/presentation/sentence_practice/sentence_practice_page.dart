import 'package:daily_sentences/application/exercise/navigate_sentences.dart';
import 'package:daily_sentences/presentation/exercise/exercise_notifier.dart';
import 'package:daily_sentences/presentation/exercise/exercise_state.dart';
import 'package:daily_sentences/presentation/sentence_navigation/sentence_navigation_notifier.dart';
import 'package:daily_sentences/presentation/sentence_navigation/sentence_navigation_state.dart';
import 'package:daily_sentences/presentation/speech/speech_controls.dart';
import 'package:daily_sentences/presentation/speech/learn_speech_notifier.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SentencePracticePage extends StatefulWidget {
  const SentencePracticePage({required this.selection, super.key});

  final SentenceSelection selection;

  @override
  State<SentencePracticePage> createState() => _SentencePracticePageState();
}

class _SentencePracticePageState extends State<SentencePracticePage> {
  late final SentenceNavigationNotifier _sentenceNavigation;
  late final ExerciseNotifier _exercise;
  late final LearnSpeechNotifier _learnSpeech;
  String? _activeSentenceKey;

  @override
  void initState() {
    super.initState();
    _sentenceNavigation = context.read<SentenceNavigationNotifier>();
    _exercise = context.read<ExerciseNotifier>();
    _learnSpeech = context.read<LearnSpeechNotifier>();
    _sentenceNavigation.addListener(_onSentenceNavigationChanged);
    Future<void>.microtask(
      () => _sentenceNavigation.loadSelection(widget.selection),
    );
  }

  void _onSentenceNavigationChanged() {
    final state = _sentenceNavigation.state;
    if (state is! SentenceNavigationReady) {
      return;
    }
    final position = state.position;
    final key =
        '${position.selection.contentVersion}\u0000'
        '${position.selection.category}\u0000'
        '${position.packageIndex}\u0000${position.sentenceIndex}';
    if (key == _activeSentenceKey) {
      return;
    }
    _activeSentenceKey = key;
    _learnSpeech.loadSentence(text: position.sentence.text);
    _exercise.loadSentence(text: position.sentence.text);
  }

  @override
  void dispose() {
    _sentenceNavigation.removeListener(_onSentenceNavigationChanged);
    _sentenceNavigation.clearSelection(notify: false);
    _learnSpeech.clearSentence(notify: false);
    _exercise.clearSentence(notify: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SentenceNavigationNotifier>().state;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.selection.category.replaceAll('_', ' ')),
      ),
      body: switch (state) {
        SentenceNavigationLoading() => const Center(
          child: CircularProgressIndicator(),
        ),
        SentenceNavigationFailure(:final message) => _FailureView(
          message: message,
          onRetry: context.read<SentenceNavigationNotifier>().retry,
        ),
        SentenceNavigationReady(:final position) => _PracticeContent(
          position: position,
          onNext: position.hasNext
              ? context.read<SentenceNavigationNotifier>().moveNext
              : null,
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _FailureView extends StatelessWidget {
  const _FailureView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onRetry,
            child: const Text('Retry sentences'),
          ),
        ],
      ),
    );
  }
}

class _PracticeContent extends StatelessWidget {
  const _PracticeContent({required this.position, required this.onNext});

  final SentencePosition position;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final exercise = context.watch<ExerciseNotifier>();
    final state = exercise.state;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<ExerciseMode>(
          segments: const [
            ButtonSegment(value: ExerciseMode.learn, label: Text('Learn')),
            ButtonSegment(
              value: ExerciseMode.dictation,
              label: Text('Dictation'),
            ),
          ],
          selected: {
            state.mode == ExerciseMode.learn
                ? ExerciseMode.learn
                : ExerciseMode.dictation,
          },
          onSelectionChanged: (selection) {
            if (selection.single == ExerciseMode.learn) {
              exercise.selectLearn();
            } else {
              exercise.openExercise();
            }
          },
        ),
        const SizedBox(height: 16),
        if (state.mode == ExerciseMode.learn) _LearnContent(position: position),
        if (state.mode == ExerciseMode.dictation ||
            state.mode == ExerciseMode.rewrite)
          _DictationContent(
            position: position,
            exercise: exercise,
            state: state,
          ),
        const SizedBox(height: 16),
        FilledButton(onPressed: onNext, child: const Text('Next sentence')),
      ],
    );
  }
}

class _LearnContent extends StatelessWidget {
  const _LearnContent({required this.position});

  final SentencePosition position;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          position.sentence.text,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(position.sentence.translation),
        if (position.sentence.usages.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Usage'),
          ...position.sentence.usages.map(Text.new),
        ],
        const SizedBox(height: 16),
        const SpeechControls.forLearn(),
      ],
    );
  }
}

class _DictationContent extends StatelessWidget {
  const _DictationContent({
    required this.position,
    required this.exercise,
    required this.state,
  });

  final SentencePosition position;
  final ExerciseNotifier exercise;
  final ExerciseState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          state.mode == ExerciseMode.rewrite
              ? 'Rewrite the sentence.'
              : 'Listen and write the sentence.',
        ),
        const SizedBox(height: 12),
        if (state.mode == ExerciseMode.dictation)
          const SpeechControls.forDictation(),
        if (state.mode == ExerciseMode.rewrite)
          Text(
            position.sentence.text,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        const SizedBox(height: 12),
        if (state.isAnswerRevealed && state.mode == ExerciseMode.dictation)
          Text(
            position.sentence.text,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        _AnswerField(
          initialValue: state.enteredAnswer,
          label: state.mode == ExerciseMode.rewrite ? 'Rewrite' : 'Your answer',
          onChanged: exercise.updateAnswer,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: exercise.checkAnswer,
          child: const Text('Check answer'),
        ),
        if (state.mode == ExerciseMode.dictation)
          TextButton(
            onPressed: exercise.revealAnswer,
            child: const Text('Reveal original'),
          ),
        if (state.feedback != null) Text(state.feedback!),
      ],
    );
  }
}

class _AnswerField extends StatefulWidget {
  const _AnswerField({
    required this.initialValue,
    required this.label,
    required this.onChanged,
  });

  final String initialValue;
  final String label;
  final ValueChanged<String> onChanged;

  @override
  State<_AnswerField> createState() => _AnswerFieldState();
}

class _AnswerFieldState extends State<_AnswerField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant _AnswerField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.initialValue,
        selection: TextSelection.collapsed(offset: widget.initialValue.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      decoration: InputDecoration(
        labelText: widget.label,
        border: const OutlineInputBorder(),
      ),
      onChanged: widget.onChanged,
    );
  }
}

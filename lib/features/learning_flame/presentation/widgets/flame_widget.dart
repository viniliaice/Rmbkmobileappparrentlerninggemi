import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import '../../domain/models/lesson_models.dart';
import '../../domain/models/activity_adapter.dart';
import '../game/addition_game.dart';

/// Dynamic connector to integrate Flame Game Widget or appropriate high-fidelity fallbacks
class FlameWidget extends StatefulWidget {
  final LessonConfig config;
  final AdaptiveDifficulty difficulty;
  final LessonSkin skin;
  final GameplayMode gameplayMode;
  final VoidCallback onCorrect;
  final VoidCallback onWrong;
  final ValueChanged<int> onScoreChanged;
  final ValueChanged<int> onStreakChanged;
  final ValueChanged<LessonQuestion> onQuestionChanged;

  const FlameWidget({
    super.key,
    required this.config,
    required this.difficulty,
    required this.skin,
    required this.gameplayMode,
    required this.onCorrect,
    required this.onWrong,
    required this.onScoreChanged,
    required this.onStreakChanged,
    required this.onQuestionChanged,
  });

  @override
  State<FlameWidget> createState() => _FlameWidgetState();
}

class _FlameWidgetState extends State<FlameWidget> {
  late final FlameLessonGame _game;

  @override
  void initState() {
    super.initState();
    _game = FlameLessonGame(
      lessonConfig: widget.config,
      difficulty: widget.difficulty,
      skin: widget.skin,
      gameplayMode: widget.gameplayMode,
      onCorrect: widget.onCorrect,
      onWrong: widget.onWrong,
      onScoreChanged: widget.onScoreChanged,
      onStreakChanged: widget.onStreakChanged,
      onQuestionChanged: widget.onQuestionChanged,
    );
  }

  @override
  void didUpdateWidget(covariant FlameWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.difficulty != oldWidget.difficulty) {
      _game.setDifficulty(widget.difficulty);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.gameplayMode == GameplayMode.matchingCards) {
      return _MatchingCardsGame(
        config: widget.config,
        skin: widget.skin,
        onCorrect: widget.onCorrect,
        onWrong: widget.onWrong,
        onScoreChanged: widget.onScoreChanged,
        onStreakChanged: widget.onStreakChanged,
        onQuestionChanged: widget.onQuestionChanged,
      );
    }
    if (widget.gameplayMode == GameplayMode.tapChallenge) {
      return _TapChallengeGame(
        config: widget.config,
        skin: widget.skin,
        onCorrect: widget.onCorrect,
        onWrong: widget.onWrong,
        onScoreChanged: widget.onScoreChanged,
        onStreakChanged: widget.onStreakChanged,
        onQuestionChanged: widget.onQuestionChanged,
      );
    }
    return GameWidget(game: _game);
  }
}

class _MatchingCardsGame extends StatefulWidget {
  final LessonConfig config;
  final LessonSkin skin;
  final VoidCallback onCorrect;
  final VoidCallback onWrong;
  final ValueChanged<int> onScoreChanged;
  final ValueChanged<int> onStreakChanged;
  final ValueChanged<LessonQuestion> onQuestionChanged;

  const _MatchingCardsGame({
    required this.config,
    required this.skin,
    required this.onCorrect,
    required this.onWrong,
    required this.onScoreChanged,
    required this.onStreakChanged,
    required this.onQuestionChanged,
  });

  @override
  State<_MatchingCardsGame> createState() => _MatchingCardsGameState();
}

class _MatchingCardsGameState extends State<_MatchingCardsGame> {
  late LessonQuestion _question;
  late List<_CardItem> _cards;
  int? _firstSelectedIndex;
  bool _lock = false;
  int _score = 0;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _loadQuestion();
  }

  void _loadQuestion() {
    _question = widget.config.generateNextQuestion(
      currentScore: _score,
      streak: _streak,
      difficulty: AdaptiveDifficulty.easy,
    );
    widget.onQuestionChanged(_question);

    final List<_CardItem> items = [];
    if (_question.choices.isNotEmpty) {
      final pairs = _question.correctAnswer.split(', ');
      final temp = <String>[];
      for (final p in pairs) {
        final parts = p.split('=');
        if (parts.length == 2) {
          temp.add(parts[0].trim());
          temp.add(parts[1].trim());
        }
      }
      if (temp.isNotEmpty) {
        for (int i = 0; i < temp.length; i++) {
          items.add(_CardItem(
            id: i,
            content: temp[i],
            matchValue: temp[i.isEven ? i + 1 : i - 1],
          ));
        }
      } else {
        // Fallback: match choice to correct answer
        for (final choice in _question.choices.take(3)) {
          items.add(_CardItem(
            id: items.length,
            content: choice,
            matchValue: _question.correctAnswer,
          ));
          items.add(_CardItem(
            id: items.length,
            content: _question.correctAnswer,
            matchValue: choice,
          ));
        }
      }
    }
    items.shuffle();
    _cards = items;
    _firstSelectedIndex = null;
    _lock = false;
  }

  void _onCardTapped(int index) {
    if (_lock || _cards[index].isFaceUp || _cards[index].isMatched) return;

    setState(() {
      _cards[index].isFaceUp = true;
    });

    if (_firstSelectedIndex == null) {
      _firstSelectedIndex = index;
    } else {
      final first = _cards[_firstSelectedIndex!];
      final second = _cards[index];

      if (first.matchValue == second.content || second.matchValue == first.content) {
        // MATCH!
        setState(() {
          first.isMatched = true;
          second.isMatched = true;
          _firstSelectedIndex = null;
        });
        _score += 15;
        _streak++;
        widget.onScoreChanged(_score);
        widget.onStreakChanged(_streak);
        widget.onCorrect();

        if (_cards.every((c) => c.isMatched)) {
          Future.delayed(const Duration(milliseconds: 1000), () {
            if (mounted) {
              setState(() {
                _loadQuestion();
              });
            }
          });
        }
      } else {
        // WRONG!
        _lock = true;
        _streak = 0;
        widget.onStreakChanged(_streak);
        widget.onWrong();
        Future.delayed(const Duration(milliseconds: 1000), () {
          if (mounted) {
            setState(() {
              first.isFaceUp = false;
              second.isFaceUp = false;
              _firstSelectedIndex = null;
              _lock = false;
            });
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isWide = size.width > 560;

    return Container(
      padding: const EdgeInsets.all(12),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: isWide ? 4 : 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1.3,
        ),
        itemCount: _cards.length,
        itemBuilder: (context, index) {
          final card = _cards[index];
          final visible = card.isFaceUp || card.isMatched;

          return InkWell(
            onTap: () => _onCardTapped(index),
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              decoration: BoxDecoration(
                color: card.isMatched
                    ? Colors.green.shade100
                    : visible
                        ? widget.skin.primaryColor.withValues(alpha: 0.15)
                        : widget.skin.secondaryColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: visible ? widget.skin.primaryColor : Colors.white24,
                  width: 2,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                visible ? card.content : '❓',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: visible ? widget.skin.primaryColor : Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CardItem {
  final int id;
  final String content;
  final String matchValue;
  bool isFaceUp = false;
  bool isMatched = false;

  _CardItem({
    required this.id,
    required this.content,
    required this.matchValue,
  });
}

class _TapChallengeGame extends StatefulWidget {
  final LessonConfig config;
  final LessonSkin skin;
  final VoidCallback onCorrect;
  final VoidCallback onWrong;
  final ValueChanged<int> onScoreChanged;
  final ValueChanged<int> onStreakChanged;
  final ValueChanged<LessonQuestion> onQuestionChanged;

  const _TapChallengeGame({
    required this.config,
    required this.skin,
    required this.onCorrect,
    required this.onWrong,
    required this.onScoreChanged,
    required this.onStreakChanged,
    required this.onQuestionChanged,
  });

  @override
  State<_TapChallengeGame> createState() => _TapChallengeGameState();
}

class _TapChallengeGameState extends State<_TapChallengeGame> {
  late LessonQuestion _question;
  int _score = 0;
  int _streak = 0;
  bool _isAnswered = false;
  String? _selectedOption;

  @override
  void initState() {
    super.initState();
    _loadQuestion();
  }

  void _loadQuestion() {
    _question = widget.config.generateNextQuestion(
      currentScore: _score,
      streak: _streak,
      difficulty: AdaptiveDifficulty.easy,
    );
    widget.onQuestionChanged(_question);
    _isAnswered = false;
    _selectedOption = null;
  }

  void _submitOption(String option) {
    if (_isAnswered) return;

    final correct = widget.config.isAnswerCorrect(_question, option);
    setState(() {
      _isAnswered = true;
      _selectedOption = option;
    });

    if (correct) {
      _score += 10;
      _streak++;
      widget.onScoreChanged(_score);
      widget.onStreakChanged(_streak);
      widget.onCorrect();

      Future.delayed(const Duration(milliseconds: 1000), () {
        if (mounted) {
          setState(() {
            _loadQuestion();
          });
        }
      });
    } else {
      _streak = 0;
      widget.onStreakChanged(_streak);
      widget.onWrong();

      Future.delayed(const Duration(milliseconds: 1000), () {
        if (mounted) {
          setState(() {
            _isAnswered = false;
            _selectedOption = null;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.2,
            ),
            itemCount: _question.choices.length,
            itemBuilder: (context, index) {
              final opt = _question.choices[index];
              final isSelected = _selectedOption == opt;
              final isCorrectOption = widget.config.isAnswerCorrect(_question, opt);

              Color cardColor = widget.skin.secondaryColor;
              if (_isAnswered) {
                if (isSelected) {
                  cardColor = isCorrectOption ? Colors.green : Colors.red;
                } else if (isCorrectOption) {
                  cardColor = Colors.green.withValues(alpha: 0.5);
                }
              }

              return InkWell(
                onTap: () => _submitOption(opt),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    opt,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

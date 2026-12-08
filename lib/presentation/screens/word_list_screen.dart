import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../data/word_data.dart';
import '../../domain/models/word_model.dart';
import '../cubits/word/word_cubit.dart';
import '../cubits/progress/progress_cubit.dart';
import '../widgets/category_chip.dart';
import '../widgets/mastery_indicator.dart';
import '../theme/app_theme.dart';

class WordListScreen extends StatelessWidget {
  const WordListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Devoca'),
        centerTitle: false,
        actions: [
          _SearchIconButton(),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          _SearchBarInline(),
          _TypeToggle(),
          const Expanded(child: _GroupedWordList()),
        ],
      ),
    );
  }
}

// ── 검색 아이콘 & 인라인 검색창 ───────────────────────────────────────────────

class _SearchIconButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WordCubit, WordState>(
      buildWhen: (a, b) => a.searchQuery != b.searchQuery,
      builder: (context, state) {
        return IconButton(
          icon: Icon(
            state.searchQuery.isNotEmpty ? Icons.search_off : Icons.search,
          ),
          onPressed: () {
            if (state.searchQuery.isNotEmpty) {
              context.read<WordCubit>().search('');
            }
          },
          tooltip: '검색',
        );
      },
    );
  }
}

class _SearchBarInline extends StatefulWidget {
  @override
  State<_SearchBarInline> createState() => _SearchBarInlineState();
}

class _SearchBarInlineState extends State<_SearchBarInline> {
  final _controller = TextEditingController();
  bool _visible = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _visible = !_visible);
    if (!_visible) {
      _controller.clear();
      context.read<WordCubit>().search('');
    }
  }

  @override
  Widget build(BuildContext context) {
    // 외부(AppBar 버튼)에서 검색어 초기화 시 같이 닫힘
    return BlocListener<WordCubit, WordState>(
      listenWhen: (a, b) => a.searchQuery != b.searchQuery,
      listener: (_, state) {
        if (state.searchQuery.isEmpty && _visible) {
          _controller.clear();
          setState(() => _visible = false);
        }
      },
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        child: _visible
            ? Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: '영어 단어 또는 한국어 의미 검색',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: _toggle,
                    ),
                    isDense: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                  onChanged: (v) => context.read<WordCubit>().search(v),
                ),
              )
            : const SizedBox(
                width: double.infinity,
                height: 0,
              ),
      ),
    );
  }
}

// ── 타입 토글 (전체 / 개념 용어 / 코딩 실무) ─────────────────────────────────

class _TypeToggle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WordCubit, WordState>(
      buildWhen: (a, b) => a.selectedType != b.selectedType,
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              _TypeChip(
                label: '전체',
                value: null,
                selected: state.selectedType == null,
              ),
              const SizedBox(width: 8),
              _TypeChip(
                label: '개념 용어',
                value: 'concept',
                selected: state.selectedType == 'concept',
              ),
              const SizedBox(width: 8),
              _TypeChip(
                label: '코딩 실무',
                value: 'practical',
                selected: state.selectedType == 'practical',
              ),
              const SizedBox(width: 8),
              _TypeChip(
                label: 'DB',
                value: 'db',
                selected: state.selectedType == 'db',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final String? value;
  final bool selected;

  const _TypeChip({
    required this.label,
    required this.value,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = value == 'concept'
        ? AppColors.typeConcept
        : value == 'practical'
            ? AppColors.typePractical
            : value == 'db'
                ? AppColors.typeDb
                : AppColors.text; // '전체'는 중립색 (코딩 실무 초록과 구분)

    return GestureDetector(
      onTap: () => context.read<WordCubit>().filterByType(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          border: Border.all(
            color: selected ? color : theme.colorScheme.outline,
            width: selected ? 1.5 : 1.0,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            color:
                selected ? AppColors.onAccent : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

// ── 카테고리 그룹 단어 목록 ────────────────────────────────────────────────────

class _GroupedWordList extends StatelessWidget {
  const _GroupedWordList();

  List<String> _categoriesFor(String? type) {
    if (type == 'concept') return kConceptCategories;
    if (type == 'practical') return kPracticalCategories;
    if (type == 'db') return kDbCategories;
    return kCategories;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WordCubit, WordState>(
      builder: (context, state) {
        final categories = _categoriesFor(state.selectedType);

        if (state.searchQuery.isNotEmpty) {
          // 검색 중에는 일반 flat 리스트
          return _FlatWordList(words: state.filteredWords);
        }

        // 카테고리별로 filteredWords 그룹화
        final grouped = <String, List<WordModel>>{};
        for (final cat in categories) {
          final words =
              state.filteredWords.where((w) => w.category == cat).toList();
          if (words.isNotEmpty) grouped[cat] = words;
        }

        if (grouped.isEmpty) {
          return const Center(
            child: Text('단어가 없습니다', style: TextStyle(color: AppColors.muted)),
          );
        }

        return BlocBuilder<ProgressCubit, ProgressState>(
          builder: (context, progressState) {
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                ...grouped.entries.map((entry) => _CategorySection(
                      category: entry.key,
                      words: entry.value,
                      progressState: progressState,
                    )),
              ],
            );
          },
        );
      },
    );
  }
}

// ── 카테고리 섹션 (접기/펼치기) ───────────────────────────────────────────────

class _CategorySection extends StatefulWidget {
  final String category;
  final List<WordModel> words;
  final ProgressState progressState;

  const _CategorySection({
    required this.category,
    required this.words,
    required this.progressState,
  });

  @override
  State<_CategorySection> createState() => _CategorySectionState();
}

class _CategorySectionState extends State<_CategorySection> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catColor = CategoryChip.colorFor(widget.category);
    final rawType = kCategoryType[widget.category];
    final typeLabel = rawType == 'concept'
        ? '개념'
        : rawType == 'db'
            ? 'DB'
            : '실무';
    final typeBg = rawType == 'concept'
        ? AppColors.typeConcept
        : rawType == 'db'
            ? AppColors.typeDb
            : AppColors.typePractical;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 섹션 헤더
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    color: catColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  widget.category,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: typeBg.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    typeLabel,
                    style: TextStyle(
                      fontSize: 10,
                      color: typeBg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${widget.words.length}개',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        // 단어 목록
        if (_expanded)
          ...widget.words.map((word) {
            final progress =
                widget.progressState.progressFor(word.english);
            return _WordTile(word: word, progress: progress);
          }),
        Divider(
          height: 1,
          indent: 16,
          endIndent: 16,
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ],
    );
  }
}

// ── 단어 타일 ─────────────────────────────────────────────────────────────────

class _WordTile extends StatelessWidget {
  final WordModel word;
  final dynamic progress;

  const _WordTile({required this.word, required this.progress});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      title: Row(
        children: [
          Expanded(
            child: Text(
              word.english,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
          MasteryIndicator(progress: progress),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(
            word.koreanPronunciation,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            word.koreanMeaning,
            style: TextStyle(fontSize: 13, color: AppColors.muted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      onTap: () => context.push('/word/${word.english}'),
    );
  }
}

// ── 검색 결과 flat 리스트 ──────────────────────────────────────────────────────

class _FlatWordList extends StatelessWidget {
  final List<WordModel> words;

  const _FlatWordList({required this.words});

  @override
  Widget build(BuildContext context) {
    if (words.isEmpty) {
      return const Center(
        child: Text('검색 결과가 없습니다',
            style: TextStyle(color: AppColors.muted)),
      );
    }
    return BlocBuilder<ProgressCubit, ProgressState>(
      builder: (context, progressState) {
        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          itemCount: words.length,
          separatorBuilder: (_, __) => const SizedBox(height: 4),
          itemBuilder: (context, i) {
            final word = words[i];
            final progress = progressState.progressFor(word.english);
            return Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        word.english,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    CategoryChip(category: word.category, small: true),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 2),
                    Text(
                      word.koreanPronunciation,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      word.koreanMeaning,
                      style:
                          TextStyle(fontSize: 13, color: AppColors.muted),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                trailing: MasteryIndicator(progress: progress),
                onTap: () => context.push('/word/${word.english}'),
              ),
            );
          },
        );
      },
    );
  }
}

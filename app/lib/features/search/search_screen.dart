import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/repos/song_repository.dart';
import '../../l10n/l10n.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/song_tile.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  Timer? _debounce;
  SearchOutcome? _result;
  bool _loading = false;
  bool _semantic = true;

  /// Set when the local search pipeline fails (e.g. a corrupt index).
  Object? _error;

  /// Guards against an older, slower query overwriting a newer result.
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    if (widget.initialQuery.trim().isNotEmpty) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _run(widget.initialQuery));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    // Rebuild so the clear button follows the text field immediately,
    // without waiting for the debounced search to finish.
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 220), () => _run(value));
  }

  Future<void> _run(String query) async {
    if (!mounted) return;
    final trimmed = query.trim();
    final requestId = ++_requestId;

    if (trimmed.isEmpty) {
      // Also cancels a debounce that was scheduled before the field was
      // cleared programmatically (the clear button does not fire onChanged).
      _debounce?.cancel();
      setState(() {
        _result = null;
        _error = null;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final outcome = await ref
          .read(songRepositoryProvider)
          .search(trimmed, semantic: _semantic);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _result = outcome;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.searchTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: _run,
              decoration: InputDecoration(
                hintText: context.l10n.searchSemanticHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _controller.clear();
                          _run('');
                        },
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                FilterChip(
                  avatar: const Icon(Icons.auto_awesome, size: 18),
                  label: Text(context.l10n.searchByMeaning),
                  selected: _semantic,
                  onSelected: (value) {
                    setState(() => _semantic = value);
                    _run(_controller.text);
                  },
                ),
                const Spacer(),
                if (_result != null && !_loading)
                  Text(
                    context.l10n.searchStats(
                      _result!.items.length,
                      (_result!.elapsedMicros / 1000).toStringAsFixed(1),
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildBody(theme)),
        ],
      ),
    );
  }

  String _resultLabel(SearchOutcome result) {
    final terms = result.terms.take(5).join(', ');
    final suffix = terms.isEmpty ? '' : ' · $terms';
    return switch (result.engine) {
      SemanticEngine.onnx => '${context.l10n.searchEngineOnnx}$suffix',
      SemanticEngine.tfidf => '${context.l10n.searchEngineTfidf}$suffix',
      SemanticEngine.none => '${context.l10n.searchEngineLexical}$suffix',
    };
  }

  Widget _buildBody(ThemeData theme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.error_outline,
        title: context.l10n.searchFailed,
        subtitle: '$_error',
        action: FilledButton.icon(
          onPressed: () => _run(_controller.text),
          icon: const Icon(Icons.refresh),
          label: Text(context.l10n.retry),
        ),
      );
    }

    final result = _result;
    if (result == null) {
      return EmptyState(
        icon: Icons.travel_explore,
        title: context.l10n.searchEmptyTitle,
        subtitle: context.l10n.searchEmptySubtitle,
      );
    }

    if (result.items.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: context.l10n.searchNoResults,
        subtitle: context.l10n.searchNoResultsSubtitle,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: result.items.length + 1,
      separatorBuilder: (_, __) => const Divider(indent: 76),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text(
              _resultLabel(result),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }
        return SongTile(
          song: result.items[index - 1],
          showScore: true,
          showBook: true,
        );
      },
    );
  }
}

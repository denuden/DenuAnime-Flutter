import 'dart:async';

import 'package:denuanime/features/anime/domain/entities/producer_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/common/presentation/dialog/picker_dialog.dart';
import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:denuanime/utils/core/error_message.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class ProducerMultiSelectDialog extends StatefulWidget {
  final AnimeRepo repo;
  final List<ProducerModel> selected;

  const ProducerMultiSelectDialog({
    super.key,
    required this.repo,
    required this.selected,
  });

  /// How long typing must pause before it searches.
  static const searchDelay = Duration(milliseconds: 400);

  @override
  State<ProducerMultiSelectDialog> createState() =>
      _ProducerMultiSelectDialogState();
}

class _ProducerMultiSelectDialogState extends State<ProducerMultiSelectDialog> {
  // Keyed by mal_id instead of object identity. Search results come back as
  // brand new ProducerModel instances from the API, so we can't rely on
  // "same object reference" like the genre dialog does — we cross-reference
  // by id instead.
  late final Map<int, ProducerModel> selectedMap;
  late final Set<int> _initialIds;

  Timer? _debounce;
  String _query = '';
  Async<List<ProducerModel>> _results = const AsyncLoading();
  bool _isSearching = true;
  // what [_results] answers, which is not what was typed since
  String _resultsQuery = '';

  // goes up with every change of the search, so a late answer is dropped
  int _searchId = 0;

  @override
  void initState() {
    super.initState();
    selectedMap = {
      for (final e in widget.selected)
        if (e.mal_id != null) e.mal_id!: e,
    };
    _initialIds = selectedMap.keys.toSet();
    _search();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    final query = value.trim();
    if (query == _query) return;
    _debounce?.cancel();
    _searchId++;
    setState(() {
      _query = query;
      _showSearching();
    });
    _debounce = Timer(ProducerMultiSelectDialog.searchDelay, _search);
  }

  // the last list stays until the new one is here, so it doesn't jump
  void _showSearching() {
    _isSearching = true;
    if (_results is! AsyncData) _results = const AsyncLoading();
  }

  Future<void> _search() async {
    final id = ++_searchId;
    final query = _query;
    Async<List<ProducerModel>> results;
    try {
      results = AsyncData(await widget.repo.getProducers(query: query));
    } catch (e) {
      results = AsyncFailure(errorMessage(e));
    }
    if (!mounted || id != _searchId) return;
    setState(() {
      _results = results;
      _resultsQuery = query;
      _isSearching = false;
    });
  }

  void _retry() {
    setState(_showSearching);
    _search();
  }

  void _toggleSelected(ProducerModel item) {
    final id = item.mal_id;
    if (id == null) return;
    setState(() {
      if (selectedMap.containsKey(id)) {
        selectedMap.remove(id);
      } else {
        selectedMap[id] = item;
      }
    });
  }

  /// What a screen reader says when a search starts or ends.
  String get _status => _isSearching
      ? 'Searching'
      : switch (_results) {
          AsyncData(:final value) => '${value.length} found',
          _ => "Couldn't load this",
        };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PickerDialog(
      title: 'Producers & Studios',
      hasChanges: !setEquals(_initialIds, selectedMap.keys.toSet()),
      onApply: () => Navigator.pop(context, selectedMap.values.toList()),
      children: [
        // Search
        TextField(
          onChanged: _onSearchChanged,
          enableInlinePrediction: false,
          autocorrect: false,
          decoration: InputDecoration(
            hintText: 'Search producers or studios...',
            prefixIcon: const Icon(Icons.search),
            isDense: true,
            constraints: const BoxConstraints(minHeight: 46),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        const SizedBox(height: 8),

        // always takes its height, so the list below stays where it is
        Semantics(
          liveRegion: true,
          label: _status,
          child: SizedBox(
            height: 4,
            width: double.infinity,
            child: _isSearching && _results is AsyncData
                ? const ExcludeSemantics(child: LinearProgressIndicator())
                : null,
          ),
        ),

        _buildSelected(theme),
        const SizedBox(height: 8),

        // Chips
        switch (_results) {
          AsyncIdle() || AsyncLoading() => const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          ),
          AsyncFailure(:final message) => ErrorRetry(
            message: message,
            onRetry: _retry,
          ),
          AsyncData(:final value) when value.isEmpty => EmptyMessage(
            message: 'No producers or studios found for "$_resultsQuery".',
          ),
          AsyncData(:final value) => _buildChipList(value),
        },
      ],
    );
  }

  /// The count and every choice on one line that scrolls sideways. It keeps
  /// its height, so the list below doesn't move when something is chosen.
  Widget _buildSelected(ThemeData theme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Text(
              '${selectedMap.length} selected',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            for (final item in selectedMap.values)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: InputChip(
                  label: Text(item.name ?? '---'),
                  onDeleted: () => _toggleSelected(item),
                  deleteButtonTooltipMessage: 'Remove ${item.name ?? '---'}',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildChipList(List<ProducerModel> items) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((item) {
        final isSelected = selectedMap.containsKey(item.mal_id);
        return FilterChip(
          // the chip's own checkmark isn't counted in its height, so a name
          // that wraps because of it would lose its second line
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected) ...[
                const Icon(Icons.check, size: 18, color: background),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  item.name ?? '---',
                  softWrap: true,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          selected: isSelected,
          selectedColor: Theme.of(context).colorScheme.primary,
          labelStyle: TextStyle(color: isSelected ? background : white),
          onSelected: (_) => _toggleSelected(item),
          showCheckmark: false,
        );
      }).toList(),
    );
  }
}

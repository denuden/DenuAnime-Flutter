import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:denuanime/features/anime/data/datasource/anime_api_datasource.dart';
import 'package:denuanime/features/anime/data/datasource/anime_firebase_datasource.dart';
import 'package:denuanime/features/anime/data/repositories/anime_repo_impl.dart';
import 'package:denuanime/features/anime/data/request/search_anime_request.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_cubit.dart';
import 'package:denuanime/features/anime/domain/entities/producer_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/common/presentation/filter_anime_bottom_sheet.dart';
import 'package:denuanime/features/common/presentation/producer_multi_select_dialog.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/api_client.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../utils/network/fake_adapter.dart';

class _NoFirebase extends Fake implements AnimeFirebaseDatasource {
  @override
  FirebaseFirestore get firebaseFirestore => throw UnimplementedError();
  @override
  FirebaseAuth get firebaseAuth => throw UnimplementedError();
}

final _kyoAni = ProducerModel(mal_id: 2, name: 'Kyoto Animation');
final _bones = ProducerModel(mal_id: 4, name: 'Bones');
final _toei = ProducerModel(mal_id: 18, name: 'Toei Animation');

class _FakeProducersRepo extends Fake implements AnimeRepo {
  final List<String> queries = [];

  /// Answers that wait until the test completes them, by search text.
  final Map<String, Completer<List<ProducerModel>>> pending = {};
  Object? error;

  @override
  Future<List<ProducerModel>> getProducers({String query = ''}) async {
    queries.add(query);
    if (error case final error?) throw error;
    if (pending[query] case final answer?) return answer.future;
    return switch (query) {
      '' => [_kyoAni, _bones],
      'toei' => [_toei],
      _ => [],
    };
  }
}

/// A producer as the producers endpoint sends it: no `name`, only titles.
Map<String, dynamic> _json(int id, String name) => {
  'mal_id': id,
  'titles': [
    {'type': 'Synonym', 'title': 'Other $name'},
    {'type': 'Default', 'title': name},
  ],
};

void main() {
  (AnimeRepoImpl, FakeAdapter) buildRepo(List<Map<String, dynamic>> data) {
    final adapter = FakeAdapter((_, _) async => jsonBody({'data': data}));
    final dio = ApiClient.create(adapter: adapter, sleep: FakeClock().sleep);
    return (AnimeRepoImpl(AnimeApiDatasource(dio), _NoFirebase()), adapter);
  }

  bool isSelected(WidgetTester tester, String name) =>
      tester.widget<FilterChip>(find.widgetWithText(FilterChip, name)).selected;

  /// In the line of choices above the results.
  Finder chosen(String name) => find.widgetWithText(InputChip, name);

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(ProducerMultiSelectDialog),
        matching: find.byType(TextField),
      ),
      text,
    );
    await tester.pump(ProducerMultiSelectDialog.searchDelay);
    await tester.pumpAndSettle();
  }

  /// Opens the picker alone. The result lands in [onResult].
  Future<void> pumpPicker(
    WidgetTester tester,
    AnimeRepo repo, {
    List<ProducerModel> selected = const [],
    void Function(List<ProducerModel>?)? onResult,
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: darkMode,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final result = await showDialog<List<ProducerModel>>(
                  context: context,
                  builder: (_) =>
                      ProducerMultiSelectDialog(repo: repo, selected: selected),
                );
                onResult?.call(result);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  /// The filter sheet, reopened with what was applied last, as Explore does.
  Future<SearchAnimeRequest? Function()> pumpSheet(
    WidgetTester tester,
    AnimeRepo repo,
  ) async {
    SearchAnimeRequest? applied;
    await tester.pumpWidget(
      RepositoryProvider<AnimeRepo>.value(
        value: repo,
        child: MaterialApp(
          theme: darkMode,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async =>
                    applied = await showModalBottomSheet<SearchAnimeRequest>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => AnimeFilterBottomSheet(
                        request: applied ?? const SearchAnimeRequest(),
                      ),
                    ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    return () => applied;
  }

  Future<void> openSheetPicker(WidgetTester tester, String label) async {
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  test('APP-34 a search asks the API by name and reads the names', () async {
    final (repo, adapter) = buildRepo([_json(2, 'Kyoto Animation')]);
    final producers = await repo.getProducers(query: 'KyoAni');

    expect(adapter.calls.single.uri.path, endsWith('/producers'));
    expect(adapter.calls.single.uri.queryParameters['q'], 'KyoAni');
    expect(producers.single.mal_id, 2);
    expect(producers.single.name, 'Kyoto Animation');
  });

  test('APP-34 an exact name comes before more popular matches', () async {
    final (repo, adapter) = buildRepo([
      for (var i = 0; i < 80; i++) _json(900000 + i, 'Studio Ming $i'),
      _json(900100, 'ING'),
    ]);
    final producers = await repo.getProducers(query: 'ing');
    expect(producers.first.name, 'ING');
    expect(producers, hasLength(50));
    expect(adapter.calls.single.uri.queryParameters['limit'], '100');
  });

  testWidgets('APP-34 typing a name lists what the search found', (
    tester,
  ) async {
    final repo = _FakeProducersRepo();
    await pumpPicker(tester, repo);
    await search(tester, 'toei');

    expect(repo.queries, ['', 'toei']);
    expect(find.widgetWithText(FilterChip, 'Toei Animation'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Bones'), findsNothing);
  });

  testWidgets('APP-35 applying sends every chosen producer', (tester) async {
    final applied = await pumpSheet(tester, _FakeProducersRepo());
    await openSheetPicker(tester, 'Select producers or studios');
    await tester.tap(find.text('Kyoto Animation'));
    await tester.tap(find.text('Bones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();

    expect(applied()?.toQueryParameters(), {'producers': '2,4'});
  });

  test('APP-35 later pages keep the producers and other filters', () async {
    final adapter = FakeAdapter(
      (_, _) async => jsonBody({
        'pagination': {'current_page': 1, 'has_next_page': true},
        'data': [
          {'mal_id': 1, 'title': 'Any'},
        ],
      }),
    );
    final dio = ApiClient.create(adapter: adapter, sleep: FakeClock().sleep);
    final cubit = AnimeCubit(
      animeRepo: AnimeRepoImpl(AnimeApiDatasource(dio), _NoFirebase()),
    );
    addTearDown(cubit.close);
    await cubit.searchAnime(
      const SearchAnimeRequest(producers: '2,4', type: 'tv'),
    );
    await cubit.loadMoreAnime();

    final query = adapter.calls.last.uri.queryParameters;
    expect(query['page'], '2');
    expect(query['producers'], '2,4');
    expect(query['type'], 'tv');
  });

  testWidgets('APP-36 a choice stays while searching for another', (
    tester,
  ) async {
    List<ProducerModel>? result;
    await pumpPicker(
      tester,
      _FakeProducersRepo(),
      onResult: (value) => result = value,
    );
    await tester.tap(find.text('Bones'));
    await search(tester, 'toei');
    expect(chosen('Bones'), findsOneWidget);
    expect(isSelected(tester, 'Toei Animation'), isFalse);

    await tester.tap(find.text('Toei Animation'));
    await search(tester, '');
    expect(isSelected(tester, 'Bones'), isTrue);
    expect(chosen('Toei Animation'), findsOneWidget);
    expect(find.text('2 selected'), findsOneWidget);

    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(result?.map((e) => e.mal_id), [4, 18]);
  });

  testWidgets('APP-36 choosing and removing leave the results in place', (
    tester,
  ) async {
    await pumpPicker(tester, _FakeProducersRepo(), selected: [_toei]);
    final results = find.widgetWithText(FilterChip, 'Bones');
    final before = tester.getTopLeft(results);
    await tester.tap(results);
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove Toei Animation'));
    await tester.pumpAndSettle();
    await tester.tap(results);
    await tester.pumpAndSettle();
    expect(find.text('0 selected'), findsOneWidget);
    expect(tester.getTopLeft(results), before);
  });

  for (final shouldDiscard in [true, false]) {
    testWidgets('APP-42 Back asks about unapplied choices: $shouldDiscard', (
      tester,
    ) async {
      await pumpPicker(tester, _FakeProducersRepo());
      await tester.tap(find.text('Bones'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text(shouldDiscard ? 'Discard' : 'Keep choosing'));
      await tester.pumpAndSettle();
      expect(
        find.byType(ProducerMultiSelectDialog),
        shouldDiscard ? findsNothing : findsOneWidget,
      );
      if (!shouldDiscard) expect(chosen('Bones'), findsOneWidget);
    });
  }

  testWidgets('APP-42 a tap outside asks, and not without changes', (
    tester,
  ) async {
    await pumpPicker(tester, _FakeProducersRepo(), selected: [_bones]);
    final results = find.widgetWithText(FilterChip, 'Bones');
    await tester.tap(results);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep choosing'));
    await tester.pumpAndSettle();
    // chosen again: back to how it was opened
    await tester.tap(results);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsNothing);
    expect(find.byType(ProducerMultiSelectDialog), findsNothing);
  });

  testWidgets('APP-36 the filters remember the choice, Reset clears it', (
    tester,
  ) async {
    final applied = await pumpSheet(tester, _FakeProducersRepo());
    await openSheetPicker(tester, 'Select producers or studios');
    await tester.tap(find.text('Bones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();

    // the sheet shows the name again, and the picker has it selected
    await openSheetPicker(tester, 'Bones');
    expect(isSelected(tester, 'Bones'), isTrue);
    expect(isSelected(tester, 'Kyoto Animation'), isFalse);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(applied()?.producers, isNull);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Select producers or studios'), findsOneWidget);
  });

  test('APP-37 the first list is the 50 most popular', () async {
    final (repo, adapter) = buildRepo([
      for (var i = 0; i < 60; i++) _json(900000 + i, 'Studio $i'),
    ]);
    final producers = await repo.getProducers();

    final query = adapter.calls.single.uri.queryParameters;
    expect(query['order_by'], 'favorites');
    expect(query['sort'], 'desc');
    expect(query.containsKey('q'), isFalse);
    expect(producers, hasLength(50));
    expect(producers.first.name, 'Studio 0');
  });

  testWidgets('APP-38 it searches once, after typing pauses', (tester) async {
    final repo = _FakeProducersRepo();
    await pumpPicker(tester, repo);
    for (final text in ['t', 'to', 'toe', 'toei']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(repo.queries, ['']);
    await tester.pump(ProducerMultiSelectDialog.searchDelay);
    await tester.pumpAndSettle();
    expect(repo.queries, ['', 'toei']);
  });

  testWidgets('APP-38 a slow older answer does not replace the newer one', (
    tester,
  ) async {
    final repo = _FakeProducersRepo();
    final slow = repo.pending['bon'] = Completer<List<ProducerModel>>();
    await pumpPicker(tester, repo);
    await tester.enterText(find.byType(TextField), 'bon');
    await tester.pump(ProducerMultiSelectDialog.searchDelay);
    await search(tester, 'toei');
    slow.complete([_bones]);
    await tester.pumpAndSettle();

    expect(repo.queries, ['', 'bon', 'toei']);
    expect(find.text('Toei Animation'), findsOneWidget);
    expect(find.text('Bones'), findsNothing);
  });

  testWidgets('APP-38 an old answer is dropped while still typing', (
    tester,
  ) async {
    final repo = _FakeProducersRepo();
    final slow = repo.pending['bon'] = Completer<List<ProducerModel>>();
    await pumpPicker(tester, repo);
    await tester.enterText(find.byType(TextField), 'bon');
    await tester.pump(ProducerMultiSelectDialog.searchDelay);
    await tester.enterText(find.byType(TextField), 'bone');
    await tester.pump();
    slow.complete([_toei]);
    await tester.pump();

    // still the first list, and still searching
    expect(find.text('Toei Animation'), findsNothing);
    expect(find.text('Kyoto Animation'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.pump(ProducerMultiSelectDialog.searchDelay);
    await tester.pumpAndSettle();
    expect(
      find.text('No producers or studios found for "bone".'),
      findsOneWidget,
    );
  });

  testWidgets('APP-38 no match says so and keeps the choice', (tester) async {
    await pumpPicker(tester, _FakeProducersRepo(), selected: [_bones]);
    await search(tester, 'zzz');
    expect(
      find.text('No producers or studios found for "zzz".'),
      findsOneWidget,
    );
    expect(chosen('Bones'), findsOneWidget);
  });

  testWidgets('APP-38 a failed search can be retried, choices kept', (
    tester,
  ) async {
    final repo = _FakeProducersRepo();
    await pumpPicker(tester, repo, selected: [_bones]);
    repo.error = Exception('offline');
    await search(tester, 'toei');
    expect(find.text("Couldn't load this"), findsOneWidget);
    expect(chosen('Bones'), findsOneWidget);

    repo.error = null;
    await tester.ensureVisible(find.text('Try again'));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Toei Animation'), findsOneWidget);
    expect(chosen('Bones'), findsOneWidget);
  });

  test('APP-39 studios with only adult anime are left out', () async {
    final (repo, _) = buildRepo([
      _json(405, 'T-Rex'),
      _json(2, 'Kyoto Animation'),
      _json(45, 'Pink Pineapple'),
    ]);
    expect((await repo.getProducers()).map((e) => e.name), ['Kyoto Animation']);
    expect((await repo.getProducers(query: 'pin')).map((e) => e.name), [
      'Kyoto Animation',
    ]);
  });

  for (final scale in [1.0, 2.0, 3.0]) {
    testWidgets('APP-40 the picker fits 320 dp at text size $scale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final repo = _FakeProducersRepo();
      await pumpPicker(tester, repo, selected: [_toei], scale: scale);
      expect(tester.takeException(), isNull);

      // a chosen name on two lines isn't cut by its chip
      final chip = find.widgetWithText(FilterChip, 'Kyoto Animation');
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      final name = find.descendant(of: chip, matching: find.byType(Text));
      expect(
        tester.getSize(name).height,
        lessThan(tester.getSize(chip).height),
      );
      await tester.tap(chip);
      await tester.pumpAndSettle();

      // with the keyboard open: results, then no results, then a failure
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await search(tester, 'toei');
      expect(tester.takeException(), isNull);
      await search(tester, 'zzz');
      expect(tester.takeException(), isNull);
      repo.error = Exception('offline');
      await search(tester, 'yyy');
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.text('Apply').hitTestable(), findsOneWidget);
    });
  }

  testWidgets('APP-40 landscape with the keyboard open still shows the field', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 360);
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    addTearDown(tester.view.reset);
    await pumpPicker(tester, _FakeProducersRepo());
    await search(tester, 'toei');
    expect(tester.takeException(), isNull);
    expect(find.byType(TextField).hitTestable(), findsOneWidget);

    await tester.ensureVisible(find.text('Toei Animation'));
    await tester.tap(find.text('Toei Animation'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    await tester.ensureVisible(find.text('Apply'));
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.byType(ProducerMultiSelectDialog), findsNothing);
  });

  testWidgets('APP-43 more than three choices show how many more', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final producers = [
      for (var i = 0; i < 5; i++)
        ProducerModel(mal_id: i, name: 'A very long studio name $i'),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: darkMode,
        home: Scaffold(
          body: AnimeFilterBottomSheet(
            request: SearchAnimeRequest(
              producers: '0,1,2,3,4',
              selectedProducers: producers,
              genres: '1,2,3,4',
              genresName: 'Action, Adventure, Comedy, Drama',
            ),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text(' +2'));
    await tester.pumpAndSettle();
    expect(find.text(' +2').hitTestable(), findsOneWidget);
    expect(find.text(' +1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

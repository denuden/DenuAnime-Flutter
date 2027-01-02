import 'package:denuanime/features/anime/data/request/search_anime_request.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_cubit.dart';
import 'package:denuanime/features/anime/domain/entities/genre_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/common/presentation/filter_anime_bottom_sheet.dart';
import 'package:denuanime/features/main/presentation/common/dropdown_menu_filter.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGenresRepo extends Fake implements AnimeRepo {
  @override
  Future<List<GenreModel>> getAllGenres({bool refresh = false}) async => const [
    GenreModel(mal_id: 1, name: 'Action'),
    GenreModel(mal_id: 2, name: 'Drama'),
  ];
}

void main() {
  List<int> selected(AnimeCubit cubit) => switch (cubit.state.genres) {
    AsyncData(:final value) => [
      for (final genre in value)
        if (genre.is_selected) genre.mal_id!,
    ],
    _ => [],
  };

  test('APP-21 Home keeps the chosen genres when it refreshes', () async {
    final cubit = AnimeCubit(animeRepo: _FakeGenresRepo());
    addTearDown(cubit.close);
    await cubit.getAllGenres();
    expect(cubit.toggleGenre(2, true), '2');
    await cubit.getAllGenres(refresh: true);
    expect(selected(cubit), [2]);
    expect(cubit.toggleGenre(2, false), '');
    expect(selected(cubit), isEmpty);
  });

  test('APP-21 a new Home starts without the old genres', () async {
    final cubit = AnimeCubit(animeRepo: _FakeGenresRepo());
    addTearDown(cubit.close);
    await cubit.getAllGenres();
    cubit.toggleGenre(2, true);
    cubit.clearGenreSelection();
    await cubit.getAllGenres();
    expect(selected(cubit), isEmpty);
  });

  test('APP-21 each filter label has the value the API expects', () {
    String status(String label) =>
        DropdownMenuFilter.statusApiValues[DropdownMenuFilter.statusLabels
            .indexOf(label)];
    String rating(String start) =>
        DropdownMenuFilter.ratingApiValues[DropdownMenuFilter.ratingLabels
            .indexWhere((label) => label.startsWith(start))];
    expect(status('Upcoming'), 'upcoming');
    expect(status('Airing'), 'airing');
    expect(rating('R - 17+'), 'r17');
  });

  Future<AnimeCubit> pumpSheet(WidgetTester tester, {double scale = 1}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final repo = _FakeGenresRepo();
    final cubit = AnimeCubit(animeRepo: repo);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      RepositoryProvider<AnimeRepo>.value(
        value: repo,
        child: BlocProvider.value(
          value: cubit,
          child: MaterialApp(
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
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => const AnimeFilterBottomSheet(
                      request: SearchAnimeRequest(
                        start_date: '2020-10-10',
                        end_date: '2026-12-23',
                      ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return cubit;
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('APP-20 the filter sheet fits 320 dp at text size $scale', (
      tester,
    ) async {
      await pumpSheet(tester, scale: scale);
      for (var i = 0; i < 8; i++) {
        await tester.dragFrom(const Offset(160, 480), const Offset(0, -300));
        await tester.pumpAndSettle();
      }
      expect(find.text('Safe for Work'), findsNothing); // PLAY-2
      // also a Sort option, so there are two
      expect(find.text('End Date'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('APP-22 typing a title grows the sheet', (tester) async {
    await pumpSheet(tester);
    double height() =>
        tester.getSize(find.byType(AnimeFilterBottomSheet)).height;
    expect(height(), 320); // half of the screen
    await tester.dragUntilVisible(
      find.byType(TextField).first,
      find.byType(SingleChildScrollView).first,
      const Offset(0, -50),
    );
    tester
        .widget<TextField>(find.byType(TextField).first)
        .focusNode!
        .requestFocus();
    await tester.pumpAndSettle();
    expect(height(), 576); // 90%
  });

  testWidgets('APP-21 the genre picker leaves Home alone', (tester) async {
    final cubit = await pumpSheet(tester);
    await cubit.getAllGenres();
    cubit.toggleGenre(1, true);
    await tester.scrollUntilVisible(
      find.text('Select genres'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select genres'));
    await tester.pumpAndSettle();
    expect(find.text('Drama'), findsOneWidget);
    expect(selected(cubit), [1]);
  });

  testWidgets('APP-32 Exclude Unapproved is remembered and applied again', (
    tester,
  ) async {
    final repo = _FakeGenresRepo();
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

    Future<void> openAndApply({bool shouldTap = false}) async {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      if (shouldTap) {
        await tester.ensureVisible(find.text('Exclude Unapproved'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Exclude Unapproved'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();
    }

    await openAndApply(shouldTap: true);
    expect(applied?.unapproved, 'false');
    await openAndApply();
    expect(applied?.unapproved, 'false');
    await openAndApply(shouldTap: true);
    expect(applied?.unapproved, isNull);
  });

  testWidgets('APP-40 APP-42 the genre picker works in landscape and asks', (
    tester,
  ) async {
    await pumpSheet(tester);
    await tester.ensureVisible(find.text('Select genres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select genres'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(640, 360);
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Drama'));
    await tester.tap(find.text('Drama'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Drama'), findsNothing);
  });
}

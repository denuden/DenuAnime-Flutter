import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/entities/entry_model.dart';
import 'package:denuanime/features/anime/domain/entities/relation_model.dart';
import 'package:denuanime/features/anime/presentation/common/external_info_section.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Pushes extends NavigatorObserver {
  int count = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => count++;
}

void main() {
  testWidgets('APP-17 a related manga opens its link, not an anime', (
    tester,
  ) async {
    final opened = <String>[];
    final pushes = _Pushes();
    await tester.pumpWidget(
      MaterialApp(
        theme: darkMode,
        navigatorObservers: [pushes],
        home: Scaffold(
          body: SingleChildScrollView(
            child: ExternalInfoSection(
              data: const AnimeDetailsModel(
                relations: [
                  RelationModel(
                    relation: 'Adaptation',
                    entry: [
                      EntryModel(
                        mal_id: 1,
                        type: 'manga',
                        name: 'The manga',
                        url: 'https://example.com/manga/1',
                      ),
                    ],
                  ),
                ],
              ),
              onTap: opened.add,
            ),
          ),
        ),
      ),
    );
    pushes.count = 0;
    await tester.ensureVisible(find.text('The manga'));
    await tester.tap(find.text('The manga'));
    expect(opened, ['https://example.com/manga/1']);
    expect(pushes.count, 0);
  });
}

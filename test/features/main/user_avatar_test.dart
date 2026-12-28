import 'package:cached_network_image/cached_network_image.dart';
import 'package:denuanime/features/main/presentation/common/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, UserAvatar avatar) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: avatar)));

  testWidgets('AUTH-10 no photo shows the first letter of the name', (
    tester,
  ) async {
    await pump(tester, const UserAvatar(name: ' ken'));

    expect(find.text('K'), findsOneWidget);
    expect(find.byType(CachedNetworkImage), findsNothing);
  });

  testWidgets('AUTH-10 no photo and no name shows a question mark', (
    tester,
  ) async {
    await pump(tester, const UserAvatar(name: ''));

    expect(find.text('?'), findsOneWidget);
  });

  testWidgets('AUTH-10 a name starting with an emoji keeps it whole', (
    tester,
  ) async {
    await pump(tester, const UserAvatar(name: '🦊 Ken'));

    expect(find.text('🦊'), findsOneWidget);
  });

  testWidgets('AUTH-10 a photo is shown, and the letter if it fails', (
    tester,
  ) async {
    const url = 'https://example.com/me.png';
    late BuildContext context;
    late CachedNetworkImage image;
    // Built but not mounted, so the test never starts a real download.
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            final avatar =
                const UserAvatar(name: 'Ken', photo: url).build(c)
                    as ExcludeSemantics;
            final circle = avatar.child! as Container;
            image = (circle.child! as ClipOval).child! as CachedNetworkImage;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(image.imageUrl, url);

    final fallback = image.errorWidget!(context, url, Exception('offline'));
    await tester.pumpWidget(MaterialApp(home: fallback));
    expect(find.text('K'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/core/widgets/user_avatar.dart';

Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  const id = '1AbCdEfGhIjKlMnOpQrStUvWxYz_0123-45';

  testWidgets('shows initials when there is no photo', (tester) async {
    await tester.pumpWidget(wrap(const UserAvatar(name: 'Asha Kumar')));
    expect(find.text('AK'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a Drive folder link is not loaded as an image', (tester) async {
    await tester.pumpWidget(
      wrap(const UserAvatar(
        name: 'Asha Kumar',
        photoUrl: 'https://drive.google.com/drive/folders/$id',
      )),
    );
    expect(find.text('AK'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('an invalid link falls back to initials', (tester) async {
    await tester.pumpWidget(
      wrap(const UserAvatar(name: 'Asha Kumar', photoUrl: 'not a link')),
    );
    expect(find.text('AK'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
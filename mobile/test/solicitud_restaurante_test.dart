import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:savorsync/providers/auth_provider.dart';
import 'package:savorsync/screens/auth/email_verification_screen.dart';

class _Verified extends AuthProvider {
  @override
  Future<bool> verifyPendingEmail(String code) async => true;
}

void main() {
  for (final (role, notified) in [('restaurant_admin', true), ('foodie', false)]) {
    testWidgets('verificar como $role ${notified ? 'avisa' : 'no avisa'} de la solicitud',
        (tester) async {
      await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>(
        create: (_) => _Verified(),
        child: MaterialApp(
          home: EmailVerificationScreen(email: 'a@example.test', requestedRole: role),
        ),
      ));
      await tester.enterText(find.byType(TextField), '123456');
      await tester.tap(find.text('Verificar y continuar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Tu solicitud de restaurante fue enviada y puedes seguirla en PQRS'),
          notified ? findsWidgets : findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:savorsync/core/utils/business_labels.dart';
import 'package:savorsync/core/utils/token_storage.dart';
import 'package:savorsync/models/reservation_model.dart';
import 'package:savorsync/screens/restaurants/reservation_ticket_modal.dart';
import 'package:savorsync/screens/settings/academic_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('No retirar la sesión heredada hasta comprobar la lectura',()async{
    SharedPreferences.setMockInitialValues({'auth_token':'legacy','theme':'dark'});
    final prefs=await SharedPreferences.getInstance();
    final broken=TokenStorage(read:()async=>null,write:(_)async{});
    await expectLater(broken.getToken(),throwsStateError);
    expect(prefs.getString('auth_token'),'legacy');
    String? secure;
    final storage=TokenStorage(read:()async=>secure,write:(v)async{secure=v;});
    expect(await storage.getToken(),'legacy');
    expect(prefs.containsKey('auth_token'),isFalse);
    await storage.saveToken('second');
    expect(await storage.clearIfCurrentToken('legacy'),isFalse);
    expect(await storage.getToken(),'second');
    expect(await storage.clearIfCurrentToken('second'),isTrue);
    expect(await storage.getToken(),isNull);
    expect(prefs.getString('theme'),'dark');
  });

  testWidgets('MOB-16 diálogo QR con espacio acotado y referencia opaca',(tester)async{
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:AlertDialog(content:Center(
      widthFactor:1,heightFactor:1,child:EntryQr(code:'ABCDEF0123456789ABCD'))))));
    expect(tester.takeException(),isNull);
    expect(tester.getSize(find.byType(QrImageView)),const Size(190,190));
  });

  test('Vigencia de ingreso independiente del plazo de cancelación',(){
    ReservationModel booking(String state,bool admitted)=>ReservationModel.fromJson({
      'id':'demo','fechaReserva':'2026-02-01','horaReserva':'14:00:00','estado':state,'admitted':admitted});
    final time=DateTime.utc(2026,2,1,19,29);
    expect(booking('confirmada',false).ticketAt(time),isTrue);
    expect(booking('confirmada',false).ticketAt(time.add(const Duration(minutes:1))),isFalse);
    expect(booking('confirmada',true).ticketAt(time),isFalse);
    expect(booking('cancelada',false).ticketAt(time),isFalse);
    expect(booking('completada',false).ticketAt(time),isFalse);
  });

  test('Mismo instante desde epoch e ISO, fecha civil sin conversión',(){
    final d=DateTime.utc(2026,1,2,3);
    expect(businessTime(d.millisecondsSinceEpoch~/1000),'01/01/2026 · 22:00');
    expect(businessTime(d.toIso8601String()),businessTime('2026-01-01T22:00:00-05:00'));
    expect(businessTime('2026-01-01T22:00:00'),'01/01/2026 · 22:00');
    expect(businessLabel('PETICION'),'Petición');
    expect(businessLabel('en_gestion'),'En gestión');
  });

  testWidgets('El registro permite consultar el borrador sin aceptar analítica',(tester)async{
    await tester.pumpWidget(MaterialApp(home:Builder(builder:(context)=>Scaffold(
      body:TextButton(onPressed:()=>showAcademicTerms(context),child:const Text('Leer'))))));
    await tester.tap(find.text('Leer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('DEMO-2026-01'),findsOneWidget);
    expect(find.byType(Checkbox),findsNothing);
  });
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savorsync/models/reservation_model.dart';
import 'package:savorsync/screens/admin/offer_dialog.dart';
import 'package:savorsync/screens/pqrs/create_pqrs_screen.dart';
import 'package:savorsync/screens/restaurants/reservation_ticket_modal.dart';

ReservationModel booking(String status)=> ReservationModel.fromJson({
  'id':'local','estado':status,'fechaReserva':'2099-02-01','horaReserva':'14:00:00',
  'restaurantName':'Café','numPersonas':3,
});

void main(){
  test('Reservas usan hora de Bogotá y plazo estricto en los cuatro estados',(){
    final boundary=DateTime.utc(2099,2,1,19);
    for(final status in ['pendiente','confirmada','completada','cancelada']){
      final r=booking(status);
      expect(r.instant,boundary);
      expect(r.eligibleAt(boundary.subtract(const Duration(seconds:1))),['pendiente','confirmada'].contains(status));
      expect(r.eligibleAt(boundary),isFalse);
      expect(r.showTicket,status=='confirmada');
      expect(r.statusLabel.toLowerCase(),status);
    }
    expect(booking('otro').canCancel,isFalse);
  });

  testWidgets('Cancelar exige confirmación explícita', (tester) async {
    bool? result;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Builder(builder:(ctx)=>TextButton(
        onPressed:()async{result=await confirmCancellation(ctx,booking('confirmada'));},child:const Text('Abrir'))))));
    for(final action in ['Conservar','Sí, cancelar']){
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      expect(result,action=='Sí, cancelar');
    }
  });

  test('Promociones admiten dos decimales y limitan porcentaje e importe',(){
    for(final bad in ['','0','-1','4,123','100.01','NaN','1e2']){
      expect(discountError(bad,'porcentaje'),isNotNull);
    }
    expect(discountError('100','porcentaje'),isNull);
    expect(discountError('0,25','porcentaje'),isNull);
    expect(discountError('99999999.99','fijo'),isNull);
    expect(discountError('100000000','fijo'),isNotNull);
    expect(offerDate(DateTime(2026,2,1)),'01/02/2026');
  });

  for(final mode in [Brightness.light,Brightness.dark]){
    testWidgets('PQRS compacta e historial legible en $mode',(tester)async{
      tester.view.physicalSize=const Size(320,640);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(theme:ThemeData(brightness:mode),home:const Scaffold(
        body:Align(alignment:Alignment.bottomCenter,child:TicketTimeline(id:'prueba-0001',rows:[
          {'fecha':'2026-12-21T09:03:00','estado':'en_gestion','respuesta':'Recibimos tu caso.'},
          {'fecha':'2026-12-21T12:05:00','estado':'cerrada'},
        ])))));
      expect(find.byTooltip('Copiar radicado'),findsOneWidget);
      expect(find.text('En gestión'),findsOneWidget);
      expect(find.text('Cerrada'),findsOneWidget);
      expect(find.text('21/12/2026 · 09:03'),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }

  testWidgets('No envía datos incompletos ni duplica una promoción en curso',(tester)async{
    final pending=Completer<void>();
    final submissions=<Map<String,dynamic>>[];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:OfferDialog(event:false,
      save:(data){submissions.add(data);return pending.future;}))));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(submissions,isEmpty);
    await tester.enterText(find.byType(TextFormField).first,'Descuento');
    await tester.enterText(find.byType(TextFormField).last,'15,5');
    for(final key in ['Inicio','Fin']){
      final button=find.textContaining('$key ·');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seleccionar').last);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Guardar'));
    await tester.pump();
    expect(submissions.single['value'],15.5);
    expect(submissions.single['start'],submissions.single['end']);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,isNull);
    pending.completeError(Exception('simulated'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Revisa la conexión'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}

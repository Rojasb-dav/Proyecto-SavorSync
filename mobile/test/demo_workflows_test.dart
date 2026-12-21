import 'package:savorsync/models/notification_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:savorsync/models/menu_item_model.dart';
import 'package:savorsync/models/reservation_model.dart';
import 'package:savorsync/models/user_model.dart';
import 'package:savorsync/models/restaurant_model.dart';
import 'package:savorsync/core/services/api_service.dart';

void main(){
  test('Bandeja interpreta contratos de cliente y empleado',(){
    final n=NotificationModel.fromJson({'clienteId':'abc','type':'seguidor','read':true});
    expect(n.userId,'abc'); expect(n.read,isTrue);
    final internal=NotificationModel.fromJson({'userId':'xyz','type':'nueva_pqrs','read':1});
    expect(internal.userId,'xyz'); expect(internal.read,isTrue);
  });
  test('No ubicar restaurantes sin coordenadas válidas',(){
    for(final row in [{},{'latitud':91,'longitud':0},{'latitude':4.5}]){
      expect(RestaurantModel.fromJson(Map<String,dynamic>.from(row)).hasLocation,isFalse);
    }
    expect(RestaurantModel.fromJson({'latitude':4.62,'longitude':-74.08}).hasLocation,isTrue);
  });
  test('La caché pública sobrevive a la desconexión y no almacena la página autenticada',() async{
    SharedPreferences.setMockInitialValues({});
    final api=ApiService();
    final dio=api.dio;
    final stack=dio.interceptors.toList();
    addTearDown((){dio.interceptors.clear();dio.interceptors.addAll(stack);});
    var offline=false;
    dio.interceptors.clear();
    dio.interceptors.add(InterceptorsWrapper(onRequest:(req,handler){
      if(offline){
        handler.reject(DioException(requestOptions:req,type:DioExceptionType.connectionError));
      }else{
        handler.resolve(Response(requestOptions:req,statusCode:200,data:[
          {'id':req.extra['manageSession']==false?'public':'private','content':'Demo','rating':4}
        ]));
      }
    }));
    expect((await api.getPosts(asVisitor:true,page:0)).single.id,'public');
    expect((await api.getPosts(page:0)).single.id,'private');
    offline=true;
    expect((await api.getPosts(asVisitor:true,page:0)).single.id,'public');
    expect(api.offlineFeed,isTrue);
    await ApiService.invalidatePublicFeed();
    await expectLater(api.getPosts(asVisitor:true,page:0),throwsA(isA<DioException>()));
    await expectLater(api.getPosts(page:0),throwsA(isA<DioException>()));
  });
  test('Perfil privado mínimo sin datos personales',(){
    final p=UserModel.fromJson({'id':'u','username':'privado','isFollowing':false});
    expect(p.email,isEmpty);
    expect(p.phone,isNull);
    expect(p.isFollowing,isFalse);
  });
  test('El contrato de carta conserva precio y disponibilidad',(){
    final dish=MenuItemModel.fromJson({'id':'d','restaurantId':'r','name':'Pan','price':1050.50,'isAvailable':false});
    expect(dish.isAvailable,isFalse);
    expect(dish.price,1050.50);
    expect(dish.restaurantId,'r');
  });
  test('Un establecimiento ajeno no cambia de titular al deserializar',(){
    final owner=RestaurantModel.fromJson({'ownerId':'other','name':'Uno','status':'activo'});
    expect(owner.ownerId,'other');
    expect(ReservationModel.fromJson({'estado':'completada'}).estado,'completada');
  });
  test('El canal de visitante no adjunta la sesión',(){
    expect(ApiService.authRequestOptions().headers?.containsKey('Authorization')??false,isFalse);
  });
}

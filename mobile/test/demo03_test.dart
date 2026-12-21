import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:savorsync/screens/posts/create_post_screen.dart';
import 'package:savorsync/models/post_model.dart';
import 'package:savorsync/models/restaurant_model.dart';
import 'package:savorsync/models/comment_model.dart';

void main() {
  testWidgets('Una reseña en edición permite volver de la vista previa sin publicar', (tester) async {
    final post=PostModel.fromJson({'id':'sample','content':'Reseña de prueba','restaurantName':'Local de prueba','rating':3});
    await tester.pumpWidget(MaterialApp(home:CreatePostScreen(original:post)));
    await tester.tap(find.text('Vista previa'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog),findsOneWidget);
    expect(find.descendant(of:find.byType(AlertDialog), matching:find.text('Reseña de prueba')),findsOneWidget);
    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog),findsNothing);
    expect(find.text('Reseña de prueba'),findsOneWidget);
  });
  test('Galería y estado sobreviven al cambio de me gusta', () {
    final post = PostModel.fromJson({
      'imageUrls':['one','two'], 'imageUrl':'one',
      'status':'borrador', 'publicVisible':false,
    }).copyWith(likedByMe:true);
    expect(post.imageUrls, ['one','two']);
    expect(post.isPublic, isFalse);
    expect(post.status, 'borrador');
    expect(PostModel.fromJson({'imageUrl':'legacy'}).imageUrl,'legacy');
  });
  test('Catálogo sin coordenadas no inventa una distancia', () {
    final r=RestaurantModel.fromJson({'priceRange':3,'ratingAverage':4.5,'reviewsCount':2});
    expect(r.hasLocation,isFalse);
    expect(r.priceRange,3);
    expect(r.ratingAverage,4.5);
    expect(r.reviewsCount,2);
  });
  test('Respuesta conserva vínculo con el comentario raíz', () {
    expect(CommentModel.fromJson({'parentId':'root'}).parentId,'root');
  });
}

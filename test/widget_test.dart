import 'package:flutter_test/flutter_test.dart';
import 'package:betavan_mardom/app.dart';
void main(){testWidgets('home shows brand and teacher search',(tester)async{await tester.pumpWidget(const BetavanApp());expect(find.text('به توان مردم ✦'),findsOneWidget);expect(find.text('پیدا کردن معلم'),findsOneWidget);});}

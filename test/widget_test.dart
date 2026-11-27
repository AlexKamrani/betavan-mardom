import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:betavan_mardom/app.dart';
import 'package:betavan_mardom/geo_catalog.dart';

void main(){
  test('sample map data and filtering',(){
    final g=GeoCatalog({'تهران':['تهران'],'فارس':['شیراز']},{'1':['ازگل'],'2':['سعادت آباد']},false,2);
    expect(g.cities('فارس'),['شیراز']);
    expect(g.neighborhoods('تهران','تهران','1'),['ازگل']);
    expect(g.neighborhoods('فارس','شیراز','1'),isEmpty);
    expect(latinDigits('۰۹۱۲٣۴'), '091234');
  });
  testWidgets('narrow layout with larger fonts',(tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue=1.3;addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});await tester.pumpWidget(const BetavanApp());await tester.pumpAndSettle();
    final demo=find.text('دموی دانش‌آموز');await tester.ensureVisible(demo);await tester.tap(demo);await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);expect(find.text('پیدا کردن معلم'),findsOneWidget);
  });
  testWidgets('login is the initial screen and demo student opens home',(tester)async{
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BetavanApp());
    await tester.pumpAndSettle();
    expect(find.text('خوش آمدی!'),findsOneWidget);
    final demo=find.text('دموی دانش‌آموز');
    await tester.ensureVisible(demo);
    await tester.tap(demo);
    await tester.pumpAndSettle();
    expect(find.text('پیدا کردن معلم'),findsOneWidget);
    expect(find.text('دانش‌آموز ↔'),findsNothing);
  });
  testWidgets('registration form scrolls on narrow screens',(tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue=1.4;addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BetavanApp());await tester.pumpAndSettle();
    final signup=find.text('ثبت‌نام');await tester.ensureVisible(signup);await tester.tap(signup);await tester.pumpAndSettle();
    expect(find.text('ایجاد حساب کاربری'),findsOneWidget);
    final submit=find.text('ایجاد حساب');await tester.ensureVisible(submit);await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
  });
}

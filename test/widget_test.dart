import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:betavan_mardom/app.dart';
import 'package:betavan_mardom/teaching_profile.dart';
import 'package:betavan_mardom/geo_catalog.dart';

void main() {
  // Read the actual bundled catalog outside the widget test fake clock.
  TestWidgetsFlutterBinding.ensureInitialized();
  late GeoCatalog catalog;
  setUpAll(() async {
    catalog = await GeoCatalog.load();
    expect(catalog.cities('تهران'), contains('تهران'));
    expect(catalog.neighborhoods('تهران', 'تهران', '2'), contains('سعادت آباد'));
  });

  test('sample map data and filtering', () {
    final g = GeoCatalog({'تهران':['تهران'],'فارس':['شیراز']},
      {'1':['ازگل'],'2':['سعادت آباد']}, false, 2);
    expect(g.cities('فارس'), ['شیراز']);
    expect(g.neighborhoods('تهران','تهران','1'), ['ازگل']);
    expect(g.neighborhoods('فارس','شیراز','1'), isEmpty);
    expect(latinDigits('۰۹۱۲٣۴'), '091234');
  });

  Future<void> openApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(BetavanApp(initialGeo: catalog));
    await tester.pumpAndSettle();
    expect(find.text('خوش آمدی!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  void narrow(WidgetTester tester, double scale) {
    tester.view.physicalSize = const Size(320,640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> enterStudent(WidgetTester tester) async {
    final demo = find.byKey(const ValueKey('auth-demo-student'));
    expect(demo, findsOneWidget);
    await tester.ensureVisible(demo);
    await tester.pumpAndSettle();
    await tester.tap(demo);
    await tester.pumpAndSettle();
    expect(find.text('پیدا کردن معلم'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  testWidgets('narrow layout with larger fonts', (tester) async {
    narrow(tester, 1.3);
    await openApp(tester);
    await enterStudent(tester);
    final tile = find.text('پیدا کردن معلم');
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('معلم مناسب من'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login is the initial screen and demo student opens home', (tester) async {
    await openApp(tester);
    await enterStudent(tester);
    expect(find.text('دانش‌آموز ↔'), findsNothing);
  });

  testWidgets('registration form scrolls on narrow screens', (tester) async {
    narrow(tester, 1.4);
    await openApp(tester);
    final signup = find.byKey(const ValueKey('auth-signup-tab'));
    await tester.ensureVisible(signup);
    await tester.pumpAndSettle();
    await tester.tap(signup);
    await tester.pumpAndSettle();
    expect(find.text('ایجاد حساب کاربری'), findsOneWidget);
    final submit = find.text('ایجاد حساب');
    expect(submit, findsOneWidget);
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(tester.getRect(submit).overlaps(const Rect.fromLTWH(0, 0, 320, 640)), isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets('teaching profile supports multiple subjects and saves capacity', (tester) async {
    Map<String,dynamic>? saved;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:TeachingProfileForm(
      initial:const {'subjects':['ریاضی'],'hours':8,'capacity':3,'grade':'نهم','mode':'آنلاین'},
      onSave:(value) async {saved=value;return true;},
    )))));
    final physics=find.widgetWithText(FilterChip,'فیزیک');
    await tester.ensureVisible(physics);
    await tester.pumpAndSettle();
    await tester.tap(physics);
    await tester.pumpAndSettle();
    final save=find.byKey(const ValueKey('save-teaching-profile'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved?['subjects'],containsAll(['ریاضی','فیزیک']));
    expect(saved?['hours'],8);
    expect(saved?['capacity'],3);
    expect(tester.takeException(),isNull);
  });
}

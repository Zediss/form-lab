import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_lab/main.dart';
import 'package:form_lab/member.dart';
import 'package:form_lab/lessons.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Search, save and complete a lesson', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({'session': 'student'});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(FormLab(prefs));
    await tester.tap(find.text('Male'));
    await tester.enterText(find.byType(TextFormField).first, '175');
    await tester.enterText(find.byType(TextFormField).last, '72');
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Shoulders'));
    await tester.tap(find.text('Shoulders'));
    await tester.pumpAndSettle();
    expect(find.text('Front raise'), findsOneWidget);
    expect(find.text('Seated shoulder press'), findsOneWidget);
    expect(find.text('Crunch'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'curl');
    await tester.pumpAndSettle();
    expect(find.text('Bodyweight squat'), findsNothing);
    await tester.tap(find.byTooltip('Save lesson'));
    await tester.pumpAndSettle();
    expect(prefs.getStringList('student/saved'), ['Standing curl']);
    await tester.tap(find.text('Standing curl'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buy workout'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byTooltip('Pause demo'));
    await tester.scrollUntilVisible(find.text('Mark as learned'), 150);
    await tester.tap(find.text('Mark as learned'));
    await tester.pumpAndSettle();
    final member = Member(prefs, 'student');
    expect(member.recent, ['Standing curl']);
    expect(member.balance, 85000);
    expect(
        await member.buy(lessons.firstWhere((l) => l.title == 'Standing curl')),
        true);
    expect(member.balance, 85000);
    expect(Member(prefs, 'another').balance, 100000);
    await prefs.setInt('student/receipt/previous', 84000);
    expect(await member.buy(lessons.first), false);
    expect(member.balance, 1000);
    expect(member.owns(lessons.first), false);
    expect(prefs.getStringList('student/learned'), ['Standing curl']);
  });
}

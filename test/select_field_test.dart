import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:japanimport_correas/app/theme.dart';
import 'package:japanimport_correas/ui/widgets/select_field.dart';

Future<void> _pump<T>(WidgetTester tester, SelectField<T> field) => tester.pumpWidget(
  MaterialApp(
    theme: buildAppTheme(),
    home: Scaffold(body: Center(child: field)),
  ),
);

void main() {
  testWidgets('elegir una opción la entrega aunque sea la última de la lista', (tester) async {
    double? picked;
    await _pump<double>(
      tester,
      SelectField<double>(
        label: 'Medida entre asas',
        options: const [20, 22, -1],
        value: null,
        display: (v) => v < 0 ? 'No la sé' : '$v mm',
        onChanged: (v) => picked = v,
      ),
    );
    await tester.tap(find.byType(SelectField<double>));
    await tester.pumpAndSettle();
    // Antes de elegir, ninguna opción aparece marcada.
    expect(find.byIcon(Icons.check), findsNothing);
    await tester.tap(find.text('No la sé'));
    await tester.pumpAndSettle();
    expect(picked, -1);
  });

  testWidgets('una opción que vale null se distingue de cerrar la hoja', (tester) async {
    var calls = 0;
    String? picked = 'x';
    await _pump<String?>(
      tester,
      SelectField<String?>(
        label: 'Color',
        options: const ['Negro', null],
        value: 'Negro',
        display: (v) => v ?? 'Sin preferencia',
        onChanged: (v) {
          calls++;
          picked = v;
        },
      ),
    );
    await tester.tap(find.byType(SelectField<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sin preferencia'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(picked, isNull);

    // Cerrar la hoja sin elegir no cambia nada.
    await tester.tap(find.byType(SelectField<String?>));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(calls, 1);
  });
}

// Просмотр фото на весь экран и встроенный PDF-просмотрщик.

import 'package:car_list/core/widgets/app_photo_viewer.dart';
import 'package:car_list/features/car_expenses/data/datasources/garage_local_data_source.dart';
import 'package:car_list/features/car_expenses/data/models/car_model.dart';
import 'package:car_list/features/car_expenses/data/repositories/garage_repository_impl.dart';
import 'package:car_list/features/car_expenses/domain/entities/car_entity.dart';
import 'package:car_list/features/car_expenses/domain/usecases/add_expense_usecase.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_bloc.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_event.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_state.dart';
import 'package:car_list/features/car_expenses/presentation/pages/documents/pdf_viewer_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGarageLocalDataSource implements GarageLocalDataSource {
  Map<String, dynamic> data;

  _FakeGarageLocalDataSource(this.data);

  @override
  Future<Map<String, dynamic>> loadGarageData() async => data;

  @override
  Future<void> saveGarageData(Map<String, dynamic> newData) async {
    data = newData;
  }
}

CarEntity _car() => const CarEntity(
  id: 'c1',
  brand: 'Audi',
  model: 'A4',
  year: 2015,
  engineVolume: 2.0,
  currentMileage: 120000,
  oilInterval: 10000,
  oilResetMileage: 115000,
);

Future<GarageBloc> _loadBloc() async {
  final _FakeGarageLocalDataSource ds = _FakeGarageLocalDataSource({
    'cars': [CarModel.fromEntity(_car()).toJson()],
    'expenses': <dynamic>[],
    'documents': [
      {
        'id': 'd1',
        'carId': 'c1',
        'title': 'Руководство',
        'filePath': '/tmp/definitely-missing-manual.pdf',
        'addedAt': DateTime(2025, 3, 1).toIso8601String(),
        'sizeBytes': 1024,
      },
    ],
  });
  final GarageRepositoryImpl repo = GarageRepositoryImpl(localDataSource: ds);
  final GarageBloc bloc = GarageBloc(
    repository: repo,
    addExpenseUseCase: AddExpenseUseCase(repo),
  );
  bloc.add(LoadGarageEvent());
  await bloc.stream.firstWhere((state) => state is GarageLoaded);
  return bloc;
}

void main() {
  testWidgets('фото открывается на весь экран с зумом и закрывается', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => AppPhotoViewer.show(context, '/tmp/no-photo.jpg'),
            child: const Text('открыть фото'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('открыть фото'));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsNothing);
  });

  testWidgets('PDF-просмотрщик сообщает, если файла нет на диске', (
    tester,
  ) async {
    final GarageBloc bloc = await _loadBloc();
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: bloc,
          child: const PdfViewerPage(carId: 'c1', documentId: 'd1'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Руководство'), findsOneWidget);
    expect(find.text('Файл документа не найден на диске.'), findsOneWidget);
  });

  testWidgets('PDF-просмотрщик объясняет неизвестный документ', (tester) async {
    final GarageBloc bloc = await _loadBloc();
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: bloc,
          child: const PdfViewerPage(carId: 'c1', documentId: 'нет-такого'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Документ не найден'), findsOneWidget);
  });
}

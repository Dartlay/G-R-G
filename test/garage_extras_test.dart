// Тесты новых разделов: описание авто, история одометра и поиск по документам.

import 'package:car_list/features/car_expenses/data/datasources/garage_local_data_source.dart';
import 'package:car_list/features/car_expenses/data/models/car_model.dart';
import 'package:car_list/features/car_expenses/data/models/tech_document_model.dart';
import 'package:car_list/features/car_expenses/data/repositories/garage_repository_impl.dart';
import 'package:car_list/features/car_expenses/domain/entities/car_entity.dart';
import 'package:car_list/features/car_expenses/domain/entities/tech_document_entity.dart';
import 'package:car_list/features/car_expenses/domain/usecases/add_expense_usecase.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_bloc.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_event.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_state.dart';
import 'package:car_list/features/car_expenses/presentation/pages/documents/documents_page.dart';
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
  description: 'Кожа, люк, зимняя резина в комплекте',
);

Future<GarageBloc> _loadBloc({
  List<Map<String, dynamic>> documents = const [],
}) async {
  final _FakeGarageLocalDataSource ds = _FakeGarageLocalDataSource({
    'cars': [CarModel.fromEntity(_car()).toJson()],
    'expenses': <dynamic>[],
    'documents': documents,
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
  test('описание авто переживает сохранение в JSON', () {
    final Map<String, dynamic> json = CarModel.fromEntity(_car()).toJson();

    expect(json['description'], 'Кожа, люк, зимняя резина в комплекте');
    expect(
      CarModel.fromJson(json).description,
      'Кожа, люк, зимняя резина в комплекте',
    );
  });

  test('ручной ввод одометра пишет показание в историю', () async {
    final GarageBloc bloc = await _loadBloc();
    addTearDown(bloc.close);

    bloc.add(const SetCarMileageEvent(carId: 'c1', mileage: 121500));
    final GarageState state = await bloc.stream.firstWhere(
      (s) => s is GarageLoaded && s.odometerReadings.isNotEmpty,
    );

    final GarageLoaded loaded = state as GarageLoaded;
    expect(loaded.odometerReadings.single.mileage, 121500);
    expect(loaded.cars.single.currentMileage, 121500);
  });

  testWidgets('поиск по документам находит совпадение в тексте PDF', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final GarageBloc bloc = await _loadBloc(
      documents: [
        {
          'id': 'd1',
          'carId': 'c1',
          'title': 'Руководство по ремонту',
          'filePath': '/tmp/manual.pdf',
          'addedAt': DateTime(2025, 3, 1).toIso8601String(),
          'sizeBytes': 2048,
          'searchText': 'Замена ремня ГРМ каждые 60 000 км пробега',
        },
      ],
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: bloc,
          child: const DocumentsPage(carId: 'c1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Руководство по ремонту'), findsOneWidget);
    expect(find.textContaining('НАЙДЕНО: 1 ИЗ 1'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'ремня');
    await tester.pump();

    expect(find.text('Руководство по ремонту'), findsOneWidget);
    expect(find.textContaining('ремня', findRichText: true), findsWidgets);

    await tester.enterText(find.byType(TextFormField), 'сцепление');
    await tester.pump();

    expect(find.text('Руководство по ремонту'), findsNothing);
    expect(find.textContaining('По запросу ничего не нашлось'), findsOneWidget);
  });

  test('закладка страницы документа переживает JSON', () {
    final TechDocumentModel model = TechDocumentModel.fromEntity(
      TechDocumentEntity(
        id: 'd1',
        carId: 'c1',
        title: 'Руководство',
        filePath: '/tmp/manual.pdf',
        addedAt: DateTime(2025, 3, 1),
        lastPage: 7,
      ),
    );

    final Map<String, dynamic> json = model.toJson();
    expect(json['lastPage'], 7);
    expect(TechDocumentModel.fromJson(json).lastPage, 7);
  });

  test('блок запоминает последнюю прочитанную страницу', () async {
    final GarageBloc bloc = await _loadBloc(
      documents: [
        {
          'id': 'd1',
          'carId': 'c1',
          'title': 'Руководство',
          'filePath': '/tmp/manual.pdf',
          'addedAt': DateTime(2025, 3, 1).toIso8601String(),
          'sizeBytes': 1024,
        },
      ],
    );
    addTearDown(bloc.close);

    final TechDocumentEntity document =
        (bloc.state as GarageLoaded).documents.single;

    final Future<GarageState> saved = bloc.stream.firstWhere(
      (state) => state is GarageLoaded && state.documents.single.lastPage == 5,
    );
    bloc.add(UpdateTechDocumentEvent(document: document.copyWith(lastPage: 5)));

    final GarageLoaded loaded = await saved as GarageLoaded;
    expect(loaded.documents.single.lastPage, 5);
    expect(loaded.documents.single.title, 'Руководство');
  });
}

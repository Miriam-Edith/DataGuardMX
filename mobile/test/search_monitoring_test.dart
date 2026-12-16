import 'package:dataguardmx_app/core/network/api_service.dart';
import 'package:dataguardmx_app/presentation/viewmodels/search_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixtureApi extends ApiService {
  final bool fails;

  _FixtureApi({this.fails = false});

  @override
  Future<Map<String, dynamic>> search(Map<String, dynamic> params) async {
    if (fails) throw ApiException('Error controlado de QA', 503);
    return {
      'results': [
        {'id': 'fixture'},
      ],
    };
  }
}

void main() {
  test(
    'la búsqueda de QA registra el éxito y conserva los resultados',
    () async {
      final model = SearchViewModel(_FixtureApi());
      addTearDown(model.dispose);
      await model.search('consulta-ficticia');
      expect(model.results.single['id'], 'fixture');
      expect(model.error, isNull);
      expect(model.isLoading, isFalse);
    },
  );

  test('la búsqueda de QA registra el fallo y termina la carga', () async {
    final model = SearchViewModel(_FixtureApi(fails: true));
    addTearDown(model.dispose);
    await model.search('consulta-ficticia');
    expect(model.error, 'Error controlado de QA');
    expect(model.isLoading, isFalse);
  });
}

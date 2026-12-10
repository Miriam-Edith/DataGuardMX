import 'package:dataguardmx_app/domain/models/ci_pipeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('muestra los pasos reales del job móvil y contabiliza el progreso', () {
    final pipeline = CiPipeline.fromGitHub(
      {'id': 42, 'head_branch': 'main', 'status': 'in_progress'},
      [
        {'name': 'pwa', 'status': 'completed', 'conclusion': 'success'},
        {
          'name': 'mobile',
          'status': 'in_progress',
          'steps': [
            {
              'name': 'Checkout',
              'status': 'completed',
              'conclusion': 'success',
              'started_at': '2026-12-10T12:00:00Z',
              'completed_at': '2026-12-10T12:00:04Z',
            },
            {'name': 'flutter test', 'status': 'in_progress'},
          ],
        },
      ],
    );

    expect(pipeline.status, CiStatus.running);
    expect(pipeline.finished, 1);
    expect(pipeline.steps.first.duration, const Duration(seconds: 4));
    expect(pipeline.steps.last.status, CiStatus.running);
  });

  test('un trabajo móvil ausente no se interpreta como aprobado', () {
    final pipeline = CiPipeline.fromGitHub({
      'id': 42,
      'status': 'completed',
      'conclusion': 'success',
    }, []);
    expect(pipeline.status, CiStatus.unknown);
    expect(pipeline.steps, isEmpty);
  });
}

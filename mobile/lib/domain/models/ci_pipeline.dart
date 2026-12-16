enum CiStatus {
  pending,
  running,
  success,
  failed,
  cancelled,
  skipped,
  unknown;

  static CiStatus fromGitHub(Map<String, dynamic> item) {
    return switch (item['conclusion'] ?? item['status']) {
      'queued' || 'pending' || 'requested' || 'waiting' => pending,
      'in_progress' => running,
      'success' => success,
      'failure' ||
      'timed_out' ||
      'action_required' ||
      'startup_failure' => failed,
      'cancelled' || 'stale' => cancelled,
      'skipped' || 'neutral' => skipped,
      _ => unknown,
    };
  }

  bool get active => this == pending || this == running;
}

class CiStep {
  const CiStep({required this.name, required this.status, this.duration});

  final String name;
  final CiStatus status;
  final Duration? duration;
}

class CiPipeline {
  const CiPipeline({
    required this.runId,
    required this.branch,
    required this.status,
    required this.steps,
  });

  final int runId;
  final String branch;
  final CiStatus status;
  final List<CiStep> steps;

  String get url =>
      'https://github.com/Miriam-Edith/DataGuardMX/actions/runs/$runId';

  int get finished => steps
      .where((step) => !step.status.active && step.status != CiStatus.unknown)
      .length;

  factory CiPipeline.fromGitHub(Map<String, dynamic> run, List<dynamic> jobs) {
    final mobileJobs = jobs.whereType<Map<String, dynamic>>().where(
      (job) => job['name'] == 'mobile' || job['name'] == 'mobile-flutter-mvvm',
    );
    final job = mobileJobs.firstOrNull;
    final rawSteps = job?['steps'] as List<dynamic>? ?? const [];
    final steps = rawSteps
        .whereType<Map<String, dynamic>>()
        .map((step) {
          final started = DateTime.tryParse(
            step['started_at']?.toString() ?? '',
          );
          final completed = DateTime.tryParse(
            step['completed_at']?.toString() ?? '',
          );
          return CiStep(
            name: step['name']?.toString() ?? 'Paso de CI',
            status: CiStatus.fromGitHub(step),
            duration:
                started != null &&
                    completed != null &&
                    !completed.isBefore(started)
                ? completed.difference(started)
                : null,
          );
        })
        .toList(growable: false);
    final runStatus = CiStatus.fromGitHub(run);
    return CiPipeline(
      runId: run['id'] as int,
      branch: run['head_branch']?.toString() ?? 'Rama no disponible',
      status: job == null && !runStatus.active
          ? CiStatus.unknown
          : CiStatus.fromGitHub(job ?? run),
      steps: List.unmodifiable(steps),
    );
  }
}

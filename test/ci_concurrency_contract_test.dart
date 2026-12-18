import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('candidate CI uses one PR validation route and preserves exact-SHA guards', () {
    final build = File('.github/workflows/build.yml').readAsStringSync();
    final device = File('.github/workflows/device-smoke.yml').readAsStringSync();

    // Candidate commits are validated by pull_request, not by duplicate push runs.
    expect(build, contains('  push:\n    branches: [main]'));
    expect(device, contains('  push:\n    branches: [main]'));
    expect(build, contains('  pull_request:\n    branches: [main]'));
    expect(device, contains('  pull_request:\n    branches: [main]'));
    expect(build, isNot(contains('branches: [main, recovery-02/main-based-integration]')));
    expect(device, isNot(contains('branches: [main, recovery-02/main-based-integration]')));

    expect(build, contains('name: Canonical development path guard'));
    expect(device, contains('name: Canonical development path guard'));
    expect(build, contains("pr.head.ref !== 'recovery-02/main-based-integration'"));
    expect(device, contains("pr.head.ref !== 'recovery-02/main-based-integration'"));
    expect(build, contains('pr.head.sha !== targetSha'));
    expect(build, contains('types: [opened, synchronize, reopened]'));
    expect(build, isNot(contains('ready_for_review')));
    expect(build, contains('cancel-in-progress: false'));
    expect(device, contains('cancel-in-progress: false'));
    expect(build, contains('github.event.pull_request.head.sha || github.sha'));
    expect(device, contains('github.event.pull_request.head.sha || github.sha'));
    expect(device, contains('max-parallel: 2'));
    expect(build, contains(r'github.event.pull_request.number || github.ref_name'));
    expect(device, contains(r'github.event.pull_request.number || github.ref_name'));
    expect(build, isNot(contains(r'github.event.pull_request.number || github.run_id')));
    expect(device, isNot(contains(r'github.event.pull_request.number || github.run_id')));
  });

  test('exact-head recovery dispatch uses candidate workflow and skips active exact SHA', () {
    final dispatcher =
        File('.github/workflows/pr-ci-recovery-dispatcher.yml').readAsStringSync();
    final build = File('.github/workflows/build.yml').readAsStringSync();

    expect(dispatcher, contains("const workflowId = 'build.yml';"));
    expect(dispatcher, contains(".filter(run => run.event === 'pull_request')"));
    expect(dispatcher, contains('.filter(run => run.head_sha === sha)'));
    expect(dispatcher, contains("['queued', 'in_progress', 'requested', 'waiting', 'pending']"));
    expect(dispatcher, contains('SKIP_EXACT_HEAD_BUILD_ACTIVE'));
    expect(dispatcher, contains('SKIP_EXACT_HEAD_ALREADY_GREEN'));
    expect(dispatcher, contains('branch: pr.head.ref'));
    expect(dispatcher, contains('ref: pr.head.ref'));
    expect(dispatcher, contains('inputs: { target_sha: sha }'));
    expect(dispatcher, contains('run.display_title === `Arvin Build (\${sha})`'));
    expect(dispatcher, isNot(contains('const defaultBranch = repository.data.default_branch;')));
    expect(dispatcher, isNot(contains('run.pull_requests')));
    expect(build, contains('name: Verify exact requested revision'));
    expect(build, contains(r'test "$actual" = "$TARGET_SHA"'));
    expect(build, contains(r'EXACT_TARGET_SHA=$actual'));
    expect(build, contains('inputs.target_sha'));
    expect(build, contains('required: true'));
    expect(build, contains('WORKFLOW_DISPATCH_REQUIRES_CANONICAL_TARGET_SHA'));
  });

  test('parallel-wave duplicate CI path is retired', () {
    expect(File('.github/workflows/parallel-wave.yml').existsSync(), isFalse);
    final build = File('.github/workflows/build.yml').readAsStringSync();
    final device = File('.github/workflows/device-smoke.yml').readAsStringSync();

    expect(build, contains('lane: [analyze, test-0, test-1, test-2, test-3, test-4, test-5]'));
    expect(build, contains('flutter test'));
    expect(device, contains('integration_test'));
    expect(build, contains('cancel-in-progress: false'));
    expect(device, contains('cancel-in-progress: false'));
  });

  test('legacy ARVIN release dispatcher cannot cancel exact-head main validation', () {
    expect(
      File('.github/workflows/arvin-release-dispatcher.yml').existsSync(),
      isFalse,
    );
    final build = File('.github/workflows/build.yml').readAsStringSync();
    expect(build, contains('push:'));
    expect(build, contains('pull_request:'));
    expect(build, contains('workflow_dispatch:'));
  });
}

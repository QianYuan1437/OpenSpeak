import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openspeak/core/windows_nvidia.dart';

void main() {
  test('driver query agrees with nvidia-smi on the first GPU', () async {
    final sample = await sampleWindowsNvidia();
    ProcessResult reference;
    try {
      reference = await Process.run('nvidia-smi', [
        '--query-gpu=name,driver_version,memory.total',
        '--format=csv,noheader,nounits',
      ]);
    } on ProcessException {
      markTestSkipped('nvidia-smi unavailable for comparison');
      return;
    }
    if (reference.exitCode != 0) {
      markTestSkipped('NVIDIA driver unavailable for comparison');
      return;
    }
    final fields = (reference.stdout as String).trim().split('\n').first.split(',').map((s) => s.trim()).toList();
    expect(sample, isNotNull);
    expect(sample!.name, fields[0]);
    expect(sample.driver, fields[1]);
    expect(sample.totalMiB, int.parse(fields[2]));
    if (sample.usedMiB != null) expect(sample.usedMiB, inInclusiveRange(0, sample.totalMiB!));
    if (sample.utilization != null) expect(sample.utilization, inInclusiveRange(0, 100));
  }, skip: !Platform.isWindows);
}

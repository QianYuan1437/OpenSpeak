import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;

final class _Memory extends Struct {
  @Uint64()
  external int total;
  @Uint64()
  external int free;
  @Uint64()
  external int used;
}

final class _Utilization extends Struct {
  @Uint32()
  external int gpu;
  @Uint32()
  external int memory;
}

typedef NvidiaSample = ({String name, String? driver, int? totalMiB, int? usedMiB, int? utilization});

/// Query the first GPU, as on Linux. NVML is optional and driver calls may
/// block, so perform the whole query off the UI isolate.
Future<NvidiaSample?> sampleWindowsNvidia() => Isolate.run(_sample);

NvidiaSample? _sample() {
  final env = Platform.environment;
  final programFiles = env['ProgramW6432'] ?? env['ProgramFiles'];
  final paths = [
    if (env['SystemRoot'] case final root?) p.join(root, 'System32', 'nvml.dll'),
    if (programFiles != null) p.join(programFiles, 'NVIDIA Corporation', 'NVSMI', 'nvml.dll'),
  ];
  for (final path in paths) {
    if (!File(path).existsSync()) continue;
    DynamicLibrary? library;
    try {
      final lib = library = DynamicLibrary.open(path);
      final init = lib.lookupFunction<Int32 Function(), int Function()>('nvmlInit_v2');
      final shutdown = lib.lookupFunction<Int32 Function(), int Function()>('nvmlShutdown');
      if (init() != 0) continue;
      try {
        final sample = using((arena) => _readDevice(lib, arena));
        if (sample != null) return sample;
      } finally {
        shutdown();
      }
    } on ArgumentError {
      // Missing library dependency or entry point in this driver.
    } finally {
      library?.close();
    }
  }
  return null;
}

NvidiaSample? _readDevice(DynamicLibrary lib, Arena arena) {
  final getDevice = lib
      .lookupFunction<Int32 Function(Uint32, Pointer<Pointer<Void>>), int Function(int, Pointer<Pointer<Void>>)>(
        'nvmlDeviceGetHandleByIndex_v2',
      );
  final handle = arena<Pointer<Void>>();
  if (getDevice(0, handle) != 0) return null;
  final device = handle.value;
  final getName = lib
      .lookupFunction<
        Int32 Function(Pointer<Void>, Pointer<Utf8>, Uint32),
        int Function(Pointer<Void>, Pointer<Utf8>, int)
      >('nvmlDeviceGetName');
  final name = arena<Uint8>(256).cast<Utf8>();
  if (getName(device, name, 256) != 0) return null;

  final getDriver = lib.lookupFunction<Int32 Function(Pointer<Utf8>, Uint32), int Function(Pointer<Utf8>, int)>(
    'nvmlSystemGetDriverVersion',
  );
  final driver = arena<Uint8>(96).cast<Utf8>();
  final getMemory = lib
      .lookupFunction<Int32 Function(Pointer<Void>, Pointer<_Memory>), int Function(Pointer<Void>, Pointer<_Memory>)>(
        'nvmlDeviceGetMemoryInfo',
      );
  final memory = arena<_Memory>();
  final hasMemory = getMemory(device, memory) == 0;
  final getUtilization = lib
      .lookupFunction<
        Int32 Function(Pointer<Void>, Pointer<_Utilization>),
        int Function(Pointer<Void>, Pointer<_Utilization>)
      >('nvmlDeviceGetUtilizationRates');
  final utilization = arena<_Utilization>();
  return (
    name: name.toDartString(),
    driver: getDriver(driver, 96) == 0 ? driver.toDartString() : null,
    totalMiB: hasMemory ? memory.ref.total ~/ (1024 * 1024) : null,
    usedMiB: hasMemory ? memory.ref.used ~/ (1024 * 1024) : null,
    utilization: getUtilization(device, utilization) == 0 ? utilization.ref.gpu : null,
  );
}

import 'dart:ffi';
import 'dart:io';

import 'package:flutter/services.dart';

Future<int?> readPlatformFreeMemory(
  MethodChannel channel,
  int? Function(String meminfo) parseMemAvailable,
) async {
  if (Platform.isAndroid) {
    return channel.invokeMethod<int>('freeMemory');
  }
  if (Platform.isLinux) {
    // A small file the kernel writes on the spot: read in one go.
    return parseMemAvailable(File('/proc/meminfo').readAsStringSync());
  }
  if (Platform.isWindows) return _windowsFreeMemory();
  return null;
}

// MEMORYSTATUSEX: a 4-byte size, a 4-byte load, then seven 8-byte counts;
// the free physical memory is the second count.
const _statusSize = 64;
const _freePhysicalOffset = 16;

// LMEM_ZEROINIT: LocalAlloc hands the block back filled with zeros.
const _zeroed = 0x40;

// Windows' own allocator, so no package is needed for one small block.
int? _windowsFreeMemory() {
  final kernel32 = DynamicLibrary.open('kernel32.dll');
  final localAlloc = kernel32
      .lookupFunction<
        Pointer<Uint8> Function(Uint32, IntPtr),
        Pointer<Uint8> Function(int, int)
      >('LocalAlloc');
  final localFree = kernel32
      .lookupFunction<
        Pointer<Void> Function(Pointer<Uint8>),
        Pointer<Void> Function(Pointer<Uint8>)
      >('LocalFree');
  final globalMemoryStatusEx = kernel32
      .lookupFunction<
        Int32 Function(Pointer<Uint8>),
        int Function(Pointer<Uint8>)
      >('GlobalMemoryStatusEx');

  final status = localAlloc(_zeroed, _statusSize);
  if (status == nullptr) return null;
  try {
    status.cast<Uint32>().value = _statusSize;
    if (globalMemoryStatusEx(status) == 0) return null;
    return Pointer<Uint64>.fromAddress(
      status.address + _freePhysicalOffset,
    ).value;
  } finally {
    localFree(status);
  }
}

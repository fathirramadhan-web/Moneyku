import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';

typedef _InitNative = Int32 Function(Pointer<Utf8> dataDir);
typedef _InitDart = int Function(Pointer<Utf8> dataDir);

typedef _CallNative = Pointer<Utf8> Function(Pointer<Utf8> action, Pointer<Utf8> payload);
typedef _CallDart = Pointer<Utf8> Function(Pointer<Utf8> action, Pointer<Utf8> payload);

typedef _FreeNative = Void Function(Pointer<Utf8> ptr);
typedef _FreeDart = void Function(Pointer<Utf8> ptr);

class RustBridge {
  RustBridge._();
  static final RustBridge instance = RustBridge._();

  static const MethodChannel _storageChannel = MethodChannel('moneyku/storage');

  DynamicLibrary? _lib;
  _InitDart? _initFn;
  _CallDart? _callFn;
  _FreeDart? _freeFn;
  bool _initialized = false;

  Future<void> init({String? dataDirOverride}) async {
    if (_initialized) return;

    _lib = _openLibrary();
    _initFn = _lib!.lookupFunction<_InitNative, _InitDart>('moneyku_init');
    _callFn = _lib!.lookupFunction<_CallNative, _CallDart>('moneyku_call');
    _freeFn = _lib!.lookupFunction<_FreeNative, _FreeDart>('moneyku_free_string');

    final dataDir = dataDirOverride ?? await _resolveDataDir();
    final cDir = dataDir.toNativeUtf8();
    try {
      _initFn!(cDir);
    } finally {
      calloc.free(cDir);
    }
    _initialized = true;
  }

  DynamicLibrary _openLibrary() {
    if (Platform.isAndroid) {
      return DynamicLibrary.open('libmoneyku_core.so');
    }
    if (Platform.isWindows) {
      final candidates = [
        'moneyku_core.dll',
        'target/release/moneyku_core.dll',
        'target/debug/moneyku_core.dll',
      ];
      for (final p in candidates) {
        if (File(p).existsSync()) {
          return DynamicLibrary.open(p);
        }
      }
      return DynamicLibrary.open('moneyku_core.dll');
    }
    if (Platform.isMacOS || Platform.isIOS) {
      return DynamicLibrary.process();
    }
    return DynamicLibrary.open('libmoneyku_core.so');
  }

  Future<String> _resolveDataDir() async {
    if (Platform.isAndroid) {
      try {
        final dir = await _storageChannel.invokeMethod<String>('getDataDir');
        if (dir != null && dir.isNotEmpty) return '$dir/moneyku';
      } catch (_) {}
      return '/data/data/app.moneyku.moneyku/files/moneyku';
    }
    final base = Platform.environment['APPDATA'] ?? Directory.systemTemp.path;
    return '$base${Platform.pathSeparator}Moneyku';
  }

  Map<String, dynamic> call(String action, [Map<String, dynamic>? payload]) {
    if (!_initialized || _callFn == null || _freeFn == null) {
      throw StateError('RustBridge not initialized');
    }
    final cAct = action.toNativeUtf8();
    final cPay = jsonEncode(payload ?? <String, dynamic>{}).toNativeUtf8();
    Pointer<Utf8>? resPtr;
    try {
      resPtr = _callFn!(cAct, cPay);
      final raw = resPtr.toDartString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (decoded['ok'] != true) {
        throw StateError(decoded['error']?.toString() ?? 'Rust error');
      }
      final data = decoded['data'];
      if (data is Map<String, dynamic>) return data;
      return <String, dynamic>{'value': data};
    } finally {
      calloc.free(cAct);
      calloc.free(cPay);
      if (resPtr != null) _freeFn!(resPtr);
    }
  }
}

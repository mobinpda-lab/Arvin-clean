import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';

/// A minimal append-only sink for privacy-safe JSONL trace events.
///
/// Implementations must preserve the order in which [writeLine] is awaited.
abstract interface class ArvinJsonlTraceWriter {
  Future<void> writeLine(String line);
  Future<void> flush();
  Future<void> close();
}

/// Writes one JSON object per line to an independent file.
class ArvinFileJsonlTraceWriter implements ArvinJsonlTraceWriter {
  ArvinFileJsonlTraceWriter(this.file);

  final File file;
  IOSink? _sink;
  // Construct the queue's initial completion in Zone.root. Creating this
  // Future in a Flutter FakeAsync Zone can strand its first continuation
  // while a real-async storage Runner is active.
  Future<void> _tail = Zone.root.run(() => Future<void>.value());
  bool _closed = false;

  Future<void> _enqueue(Future<void> Function() action) {
    if (_closed) {
      return Future<void>.error(StateError('Trace writer is closed'));
    }
    final next = _tail.then((_) => action());
    // Keep the serialization queue usable after a failed write while still
    // returning that failure to the operation that attempted the write.
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return next;
  }

  @override
  Future<void> writeLine(String line) => _enqueue(() async {
        _sink ??= file.openWrite(mode: FileMode.append);
        _sink!.writeln(line);
        await _sink!.flush();
      });

  @override
  Future<void> flush() => _enqueue(() async {
        await _sink?.flush();
      });

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await _tail;
      await _sink?.flush();
    } finally {
      await _sink?.close();
      _sink = null;
    }
  }
}

/// Retains both failures when product work and diagnostic persistence fail.
class ArvinTraceDualFailure implements Exception {
  const ArvinTraceDualFailure({
    required this.productError,
    required this.productStackTrace,
    required this.writerError,
    required this.writerStackTrace,
  });
  final Object productError;
  final StackTrace productStackTrace;
  final Object writerError;
  final StackTrace writerStackTrace;
  @override
  String toString() => 'Product failed: $productError; trace writer failed: $writerError';
}

/// Captures an already-started Future's outcome without allowing an early
/// asynchronous error to become unhandled while the trace START event is written.
class _TraceFutureOutcome<T> {
  const _TraceFutureOutcome.value(this.value)
      : error = null,
        stackTrace = null;
  const _TraceFutureOutcome.error(this.error, this.stackTrace) : value = null;

  final T? value;
  final Object? error;
  final StackTrace? stackTrace;

  T unwrap() {
    final failure = error;
    if (failure != null) {
      Error.throwWithStackTrace(failure, stackTrace!);
    }
    return value as T;
  }
}

/// A single operation that has emitted START but has not emitted a terminal
/// event. This snapshot is intentionally value-free.
class ArvinOpenTraceOperation {
  const ArvinOpenTraceOperation({
    required this.operationId,
    required this.operationName,
    required this.startedAt,
  });

  final String operationId;
  final String operationName;
  final DateTime startedAt;
}

class _TraceWriterOutcome {
  const _TraceWriterOutcome.success()
      : error = null,
        stackTrace = null;

  const _TraceWriterOutcome.failure(this.error, this.stackTrace);

  final Object? error;
  final StackTrace? stackTrace;

  void rethrowIfFailed() {
    final failure = error;
    if (failure != null) {
      Error.throwWithStackTrace(failure, stackTrace!);
    }
  }
}

/// Structured asynchronous tracing. Configure an independent writer in tests
/// or diagnostics tooling; the default instance remains developer.log-only
/// until a writer is explicitly attached.
class ArvinAsyncTrace {
  ArvinAsyncTrace({ArvinJsonlTraceWriter? writer}) : _writer = writer;

  static final Object _zoneOperationIdKey = Object();
  static final Object _zoneParentOperationIdKey = Object();
  static int _idCounter = 0;

  ArvinJsonlTraceWriter? _writer;
  // The trace queue may be first used from a WidgetTester's FakeAsync Zone.
  // Its initial Future must therefore complete on the real root event loop,
  // otherwise the first writer dispatch can remain queued until a frame pump
  // that cannot run while native storage owns runAsync.
  Future<void> _writeTail = Zone.root.run(() => Future<void>.value());
  final Map<String, ArvinOpenTraceOperation> _open = {};
  final List<Object> _compatibilityWriterFailures = [];
  bool _closed = false;

  void attachWriter(ArvinJsonlTraceWriter writer) {
    if (_closed) throw StateError('Trace is closed');
    if (_writer != null) throw StateError('A trace writer is already attached');
    _writer = writer;
  }

  /// The operation currently owning this async Zone, when one exists.
  String? get currentOperationId => Zone.current[_zoneOperationIdKey] as String?;

  /// The parent operation captured when the current trace Zone was created.
  String? get currentParentOperationId =>
      Zone.current[_zoneParentOperationIdKey] as String?;

  /// The correlation ID inherited by the current trace Zone.
  String? get currentCorrelationId =>
      Zone.current['arvin.trace.correlation'] as String?;

  List<ArvinOpenTraceOperation> get openOperations =>
      List<ArvinOpenTraceOperation>.unmodifiable(_open.values);

  List<String> get missingEndOperationIds =>
      List<String>.unmodifiable(_open.keys);

  /// Writer failures observed by the already-started Future compatibility
  /// adapter. The adapter preserves the product Future result while exposing
  /// every diagnostic failure here instead of silently discarding it.
  List<Object> get compatibilityWriterFailures =>
      List<Object>.unmodifiable(_compatibilityWriterFailures);

  String _newId(String prefix) {
    _idCounter++;
    return '$prefix-${DateTime.now().toUtc().microsecondsSinceEpoch}-$_idCounter';
  }

  String _sourceLocation() {
    final frames = StackTrace.current.toString().split('\n');
    return frames.firstWhere(
      (frame) => frame.trim().isNotEmpty && !frame.contains('arvin_async_trace.dart'),
      orElse: () => 'unknown',
    ).trim();
  }

  Future<void> _emit(Map<String, Object?> event) async {
    if (_closed) throw StateError('Trace is closed');
    final line = jsonEncode(event);
    final writer = _writer;
    if (writer != null) {
      if (Platform.environment['FLUTTER_TEST'] == 'true') {
        debugPrintSynchronously('ARVIN_TRACE_WRITE_STAGE=QUEUED event=${event['event_type'] ?? event['event']} name=${event['operation_name']}');
      }
      // The diagnostic sink is independent of the product Zone. In Flutter
      // widget tests, storage work may run inside a real-async callback while
      // the caller remains attached to FakeAsync. Scheduling the writer queue
      // in that caller Zone can leave the Future.value continuation unpumped
      // and stall schema initialization before the storage action starts.
      final writeOutcome = await Zone.root.run(() async {
        final next = _writeTail.then((_) {
          if (Platform.environment['FLUTTER_TEST'] == 'true') {
            debugPrintSynchronously('ARVIN_TRACE_WRITE_STAGE=DISPATCH event=${event['event_type'] ?? event['event']} name=${event['operation_name']}');
          }
          return writer.writeLine(line);
        });
        _writeTail =
            next.then<void>((_) {}, onError: (Object _, StackTrace __) {});
        try {
          await next;
          return const _TraceWriterOutcome.success();
        } catch (error, stackTrace) {
          // Convert the failure to data inside Zone.root. Throwing it here
          // would bypass the caller's test Zone and become an unhandled
          // isolate error instead of being observed by run()/traceFuture().
          return _TraceWriterOutcome.failure(error, stackTrace);
        }
      });
      writeOutcome.rethrowIfFailed();
      if (Platform.environment['FLUTTER_TEST'] == 'true') {
        debugPrintSynchronously('ARVIN_TRACE_WRITE_STAGE=COMPLETED event=${event['event_type'] ?? event['event']} name=${event['operation_name']}');
      }
    }
    // Log only after the independent sink accepted the event. A failed END
    // write must not leave a misleading developer.log success record.
    final consoleJsonl =
        writer == null && Platform.environment['ARVIN_TRACE_CONSOLE_JSONL'] == '1';
    developer.log(
      consoleJsonl
          ? '[ARVIN_TRACE_JSONL] $line'
          : '[ARVIN_TRACE] ${event['event_type'] ?? event['event']} ${event['operation_name']}',
      name: 'arvin.async_trace',
      level: event['event'] == 'ERROR' ? 1000 : 800,
    );
  }

  /// Runs [operation] inside an async context. Nested calls automatically
  /// inherit the parent operation ID and correlation ID through Zones.
  Future<T> run<T>({
    required String operationName,
    required Future<T> Function() operation,
    String? parentOperationId,
    String? correlationId,
  }) {
    if (_closed) {
      return Future<T>.error(StateError('Trace is closed'));
    }

    // The writer pipeline runs on the real root event loop. Deliver its final
    // result through a synchronous completer in the original caller Zone so
    // an awaiter in Flutter FakeAsync is not left waiting for a frame pump
    // after the terminal END/ERROR record has already been persisted.
    final callerZone = Zone.current;
    final completion = Completer<T>.sync();
    final inheritedParent = callerZone[_zoneOperationIdKey] as String?;
    final operationId = _newId('op');
    final parentId = parentOperationId ?? inheritedParent;
    final resolvedCorrelationId = correlationId ??
        (callerZone['arvin.trace.correlation'] as String?) ??
        _newId('corr');
    final startedAt = DateTime.now().toUtc();
    final stopwatch = Stopwatch()..start();
    final common = <String, Object?>{
      'mission_id': Platform.environment['ARVIN_MISSION_ID'] ?? 'UNSPECIFIED',
      'timestamp_utc': startedAt.toIso8601String(),
      'timestamp': startedAt.toIso8601String(),
      'operation_id': operationId,
      'parent_id': parentId,
      'parent_operation_id': parentId,
      'correlation_id': resolvedCorrelationId,
      'operation_name': operationName,
      'source_location': _sourceLocation(),
    };

    void completeSuccess(T value) {
      callerZone.run(() {
        if (!completion.isCompleted) completion.complete(value);
      });
    }

    void completeError(Object error, StackTrace stackTrace) {
      callerZone.run(() {
        if (!completion.isCompleted) {
          completion.completeError(error, stackTrace);
        }
      });
    }

    // All trace awaits and queue continuations stay in Zone.root. Only the
    // product callback is entered through the captured caller Zone, with the
    // existing trace context layered on top of it.
    unawaited(Zone.root.run(() async {
      try {
        await _emit({
          ...common,
          'event_type': 'START',
          'event': 'START',
          'elapsed_ms': 0,
          'result': 'running',
          'status': 'RUNNING',
          'exception_type': null,
          'exception_message': null,
          'error_type': null,
        });
        _open[operationId] = ArvinOpenTraceOperation(
          operationId: operationId,
          operationName: operationName,
          startedAt: startedAt,
        );

        late final T result;
        try {
          final operationFuture = callerZone.run(
            () => runZoned<Future<T>>(
              operation,
              zoneValues: {
                _zoneOperationIdKey: operationId,
                _zoneParentOperationIdKey: parentId,
                'arvin.trace.correlation': resolvedCorrelationId,
              },
            ),
          );
          result = await operationFuture;
        } catch (productError, productStackTrace) {
          stopwatch.stop();
          try {
            await _emit({
              ...common,
              'timestamp_utc': DateTime.now().toUtc().toIso8601String(),
              'timestamp': DateTime.now().toUtc().toIso8601String(),
              'event_type': 'ERROR',
              'event': 'ERROR',
              'elapsed_ms': stopwatch.elapsedMilliseconds,
              'result': 'error',
              'status': 'ERROR',
              'exception_type': productError.runtimeType.toString(),
              'exception_message': null,
              'error_type': productError.runtimeType.toString(),
            });
            _open.remove(operationId);
          } catch (writerError, writerStackTrace) {
            completeError(
              ArvinTraceDualFailure(
                productError: productError,
                productStackTrace: productStackTrace,
                writerError: writerError,
                writerStackTrace: writerStackTrace,
              ),
              productStackTrace,
            );
            return;
          }
          completeError(productError, productStackTrace);
          return;
        }

        stopwatch.stop();
        try {
          await _emit({
            ...common,
            'timestamp_utc': DateTime.now().toUtc().toIso8601String(),
            'timestamp': DateTime.now().toUtc().toIso8601String(),
            'event_type': 'END',
            'event': 'END',
            'elapsed_ms': stopwatch.elapsedMilliseconds,
            'result': 'success',
            'status': 'SUCCESS',
            'exception_type': null,
            'exception_message': null,
            'error_type': null,
          });
          _open.remove(operationId);
          completeSuccess(result);
        } catch (writerError, writerStackTrace) {
          // A failed END is never rewritten as success. Attempt an ERROR
          // record; if that also fails, retain the secondary failure and
          // leave the operation open so missing terminal evidence is visible.
          try {
            await _emit({
              ...common,
              'timestamp_utc': DateTime.now().toUtc().toIso8601String(),
              'timestamp': DateTime.now().toUtc().toIso8601String(),
              'event_type': 'ERROR',
              'event': 'ERROR',
              'elapsed_ms': stopwatch.elapsedMilliseconds,
              'result': 'error',
              'status': 'ERROR',
              'exception_type': writerError.runtimeType.toString(),
              'exception_message': null,
              'error_type': writerError.runtimeType.toString(),
            });
            _open.remove(operationId);
          } catch (secondaryWriterError) {
            _compatibilityWriterFailures.add(secondaryWriterError);
          }
          completeError(writerError, writerStackTrace);
        }
      } catch (error, stackTrace) {
        completeError(error, stackTrace);
      }
    }));

    return completion.future;
  }
  /// Compatibility adapter for existing Future-based call sites.
  ///
  /// The Future argument has already started before it reaches this wrapper.
  /// If the diagnostic writer fails, keep the product operation's original
  /// result/error while leaving the missing terminal trace visible.
  Future<T> traceFuture<T>(String operationName, Future<T> future) async {
    // Attach an error observer synchronously: [future] is already running, but
    // run() must await the START writer before it can await the product Future.
    // Retaining the outcome as data prevents a fast failure in that gap from
    // escaping the caller's Zone as an unhandled asynchronous error.
    final observed = future.then<_TraceFutureOutcome<T>>(
      _TraceFutureOutcome<T>.value,
      onError: (Object error, StackTrace stackTrace) =>
          _TraceFutureOutcome<T>.error(error, stackTrace),
    );
    try {
      return await run<T>(
        operationName: operationName,
        operation: () async => (await observed).unwrap(),
      );
    } catch (traceError, traceStackTrace) {
      // The Future was supplied already running. Observe it exactly once more
      // (awaiting a Future does not execute it again) so neither its result nor
      // its original failure is lost when START/terminal persistence fails.
      try {
        final result = await future;
        if (traceError is ArvinTraceDualFailure) {
          Error.throwWithStackTrace(traceError, traceStackTrace);
        }
        _compatibilityWriterFailures.add(traceError);
        return result;
      } catch (productError, productStackTrace) {
        if (identical(productError, traceError) ||
            traceError is ArvinTraceDualFailure) {
          Error.throwWithStackTrace(traceError, traceStackTrace);
        }
        Error.throwWithStackTrace(
          ArvinTraceDualFailure(
            productError: productError,
            productStackTrace: productStackTrace,
            writerError: traceError,
            writerStackTrace: traceStackTrace,
          ),
          productStackTrace,
        );
      }
    }
  }

  Future<void> flush() async {
    await _writeTail;
    await _writer?.flush();
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _writeTail;
    await _writer?.flush();
    await _writer?.close();
  }
}

/// The Build trace lane opts in through ARVIN_TRACE_OUTPUT. Normal app runs
/// remain developer.log-only and never create a diagnostic file implicitly.
ArvinJsonlTraceWriter? _traceWriterFromEnvironment() {
  final path = Platform.environment['ARVIN_TRACE_OUTPUT'];
  if (path == null || path.isEmpty) return null;
  return ArvinFileJsonlTraceWriter(File(path));
}

/// Process-wide compatibility facade.
final ArvinAsyncTrace arvinAsyncTrace =
    ArvinAsyncTrace(writer: _traceWriterFromEnvironment());

Future<T> arvinTraceOperation<T>(String stage, Future<T> Function() operation) async {
  var operationStarted = false;
  try {
    return await arvinAsyncTrace.run<T>(operationName: stage, operation: () {
      operationStarted = true;
      return operation();
    });
  } catch (error, stackTrace) {
    if (operationStarted) Error.throwWithStackTrace(error, stackTrace);
    return await operation(); // fallback only when START could not be written
  }
}

Future<T> arvinTraceFutureFactory<T>(String stage, Future<T> Function() createFuture) =>
    arvinTraceOperation<T>(stage, createFuture);

Future<T> arvinTraceFuture<T>(String stage, Future<T> future) =>
    arvinAsyncTrace.traceFuture<T>(stage, future);

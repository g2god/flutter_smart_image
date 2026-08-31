import 'dart:async';
import 'dart:typed_data';
import '../models/smart_image_progress.dart';

/// Callback signature for progress listeners on in-flight requests.
typedef ProgressListener = void Function(SmartImageProgress progress);

/// Encapsulates a shared in-flight task.
class _InFlightRequest {
  final Future<Uint8List> future;
  final List<ProgressListener> progressListeners = [];
  final void Function() onCancel;
  int subscriberCount = 1;

  _InFlightRequest({
    required this.future,
    required this.onCancel,
    ProgressListener? initialListener,
  }) {
    if (initialListener != null) {
      progressListeners.add(initialListener);
    }
  }

  void notifyProgress(SmartImageProgress progress) {
    for (final listener in List.of(progressListeners)) {
      listener(progress);
    }
  }
}

/// Deduplicates simultaneous requests with identical cache keys.
///
/// If multiple widgets request the exact same resource concurrently,
/// only one network request is executed and the result is shared across all callers.
class RequestDeduplicator {
  final Map<String, _InFlightRequest> _inFlight = {};

  /// Current number of active deduplicated operations.
  int get activeRequestCount => _inFlight.length;

  /// Runs or attaches to an in-flight operation for [key].
  Future<Uint8List> run({
    required String key,
    required Future<Uint8List> Function(
      void Function(SmartImageProgress progress) onProgress,
    ) fetcher,
    required void Function() onCancel,
    ProgressListener? onProgress,
  }) {
    final existing = _inFlight[key];
    if (existing != null) {
      existing.subscriberCount++;
      if (onProgress != null) {
        existing.progressListeners.add(onProgress);
      }
      return existing.future;
    }

    late final _InFlightRequest request;

    final completer = Completer<Uint8List>();
    request = _InFlightRequest(
      future: completer.future,
      onCancel: onCancel,
      initialListener: onProgress,
    );
    _inFlight[key] = request;

    fetcher((progress) {
      request.notifyProgress(progress);
    }).then((bytes) {
      if (!completer.isCompleted) {
        completer.complete(bytes);
      }
    }).catchError((Object error, StackTrace stackTrace) {
      if (!completer.isCompleted) {
        completer.completeError(error, stackTrace);
      }
    }).whenComplete(() {
      _inFlight.remove(key);
    });

    return completer.future;
  }

  /// Unsubscribes a listener or cancels the in-flight request if no subscribers remain.
  void unsubscribe(String key, {ProgressListener? onProgress}) {
    final existing = _inFlight[key];
    if (existing == null) return;

    if (onProgress != null) {
      existing.progressListeners.remove(onProgress);
    }

    existing.subscriberCount--;
    if (existing.subscriberCount <= 0) {
      _inFlight.remove(key);
      existing.onCancel();
    }
  }
}

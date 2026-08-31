import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Base class representing any image source for [SmartImage].
@immutable
abstract class SmartImageSource {
  const SmartImageSource();

  /// A unique string representation of the source for logging or identifying.
  String get identity;

  /// Validates that this source has non-empty/valid configuration.
  void validate();
}

/// Network image source identified by a remote URL.
class NetworkImageSource extends SmartImageSource {
  final String url;
  final Map<String, String>? headers;

  const NetworkImageSource({
    required this.url,
    this.headers,
  });

  @override
  String get identity => url;

  @override
  void validate() {
    if (url.trim().isEmpty) {
      throw ArgumentError.value(url, 'url', 'Image URL must not be empty.');
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NetworkImageSource &&
          runtimeType == other.runtimeType &&
          url == other.url &&
          mapEquals(headers, other.headers);

  @override
  int get hashCode => Object.hash(url, headers == null ? 0 : Object.hashAll(headers!.entries));

  @override
  String toString() => 'NetworkImageSource(url: $url)';
}

/// Local asset image source identified by an asset path.
class AssetImageSource extends SmartImageSource {
  final String asset;
  final String? package;
  final AssetBundle? bundle;

  const AssetImageSource({
    required this.asset,
    this.package,
    this.bundle,
  });

  @override
  String get identity => package != null ? '$package/$asset' : asset;

  @override
  void validate() {
    if (asset.trim().isEmpty) {
      throw ArgumentError.value(asset, 'asset', 'Asset path must not be empty.');
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssetImageSource &&
          runtimeType == other.runtimeType &&
          asset == other.asset &&
          package == other.package &&
          bundle == other.bundle;

  @override
  int get hashCode => Object.hash(asset, package, bundle);

  @override
  String toString() => 'AssetImageSource(asset: $asset, package: $package)';
}

/// Local file image source.
class FileImageSource extends SmartImageSource {
  final File file;

  const FileImageSource({
    required this.file,
  });

  @override
  String get identity => file.path;

  @override
  void validate() {
    if (file.path.trim().isEmpty) {
      throw ArgumentError.value(file.path, 'file', 'File path must not be empty.');
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FileImageSource &&
          runtimeType == other.runtimeType &&
          file.path == other.file.path;

  @override
  int get hashCode => file.path.hashCode;

  @override
  String toString() => 'FileImageSource(path: ${file.path})';
}

/// In-memory image source from raw bytes.
class MemoryImageSource extends SmartImageSource {
  final Uint8List bytes;
  final String? identifier;

  const MemoryImageSource({
    required this.bytes,
    this.identifier,
  });

  @override
  String get identity => identifier ?? 'memory_${bytes.hashCode}_${bytes.lengthInBytes}';

  @override
  void validate() {
    if (bytes.isEmpty) {
      throw ArgumentError.value(bytes, 'bytes', 'Image bytes must not be empty.');
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MemoryImageSource &&
          runtimeType == other.runtimeType &&
          (identifier != null && other.identifier != null
              ? identifier == other.identifier
              : bytes == other.bytes);

  @override
  int get hashCode => identifier?.hashCode ?? bytes.hashCode;

  @override
  String toString() => 'MemoryImageSource(bytes: ${bytes.lengthInBytes} bytes)';
}

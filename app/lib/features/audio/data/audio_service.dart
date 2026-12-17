import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

/// Plays a word's pronunciation. Recordings are kept on the device after the first play so
/// they work offline; when there's no recording (or it can't be loaded) the phone's
/// text-to-speech voice reads the word instead.
class AudioService {
  AudioService({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;
  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  bool _ttsReady = false;
  Directory? _dir;

  Future<void> play({required String? url, required String text}) async {
    await stop();
    if (url != null) {
      try {
        final file = await _cachedFile(url);
        await _player.setFilePath(file.path);
        // play() completes only when playback ends, so don't wait for it.
        unawaited(_player.play());
        return;
      } catch (error) {
        debugPrint('Audio playback failed, falling back to TTS: $error');
      }
    }
    await _speak(text);
  }

  /// Downloads a recording ahead of time so it's available offline. Failures are ignored.
  Future<void> prefetch(String? url) async {
    if (url == null) return;
    try {
      await _cachedFile(url);
    } catch (_) {
      // Best effort; play() will retry or fall back to TTS.
    }
  }

  Future<void> stop() async {
    await _player.stop();
    if (_ttsReady) await _tts.stop();
  }

  /// Size of the downloaded recordings in bytes, and how many there are.
  Future<({int files, int bytes})> cacheUsage() async {
    final dir = await _audioDir();
    var files = 0;
    var bytes = 0;
    await for (final entity in dir.list()) {
      if (entity is File) {
        files++;
        bytes += await entity.length();
      }
    }
    return (files: files, bytes: bytes);
  }

  Future<void> clearCache() async {
    await stop();
    final dir = await _audioDir();
    if (await dir.exists()) await dir.delete(recursive: true);
    _dir = null;
  }

  Future<void> dispose() async {
    await _player.dispose();
    if (_ttsReady) await _tts.stop();
  }

  Future<void> _speak(String text) async {
    if (!_ttsReady) {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.42);
      _ttsReady = true;
    }
    await _tts.speak(text);
  }

  Future<File> _cachedFile(String url) async {
    final dir = await _audioDir();
    final file = File('${dir.path}/${_fileName(url)}');
    if (await file.exists() && await file.length() > 0) return file;

    final partial = File('${file.path}.part');
    await _dio.download(
      url,
      partial.path,
      options: Options(receiveTimeout: const Duration(seconds: 15)),
    );
    return partial.rename(file.path);
  }

  Future<Directory> _audioDir() async {
    final existing = _dir;
    if (existing != null && await existing.exists()) return existing;
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/audio');
    await dir.create(recursive: true);
    return _dir = dir;
  }

  // Recordings come from our backend (`<date>-<word>.mp3`) and, for dictionary lookups, from
  // Merriam-Webster or Wiktionary; the host keeps names from different sites apart.
  static String _fileName(String url) {
    final uri = Uri.parse(url);
    final segment = uri.pathSegments.lastOrNull ?? 'audio.mp3';
    final safe = '${uri.host}_$segment'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9.\-]'), '_');
    return safe.endsWith('.mp3') ? safe : '$safe.mp3';
  }
}

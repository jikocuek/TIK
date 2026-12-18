import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

/// Error dengan kunci terjemahan (lihat l10n.dart).
class TikException implements Exception {
  TikException(this.key);
  final String key;
  @override
  String toString() => key;
}

class TikInfo {
  TikInfo({
    required this.id,
    required this.title,
    required this.author,
    required this.avatar,
    required this.cover,
    required this.play,
    required this.hdplay,
    required this.music,
    required this.musicTitle,
    required this.musicAuthor,
    required this.duration,
  });

  final String id;
  final String title;
  final String author;
  final String avatar;
  final String cover;
  final String play;
  final String hdplay;
  final String music;
  final String musicTitle;
  final String musicAuthor;
  final int duration;
}

class TikService {
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 90),
      headers: const {
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Mobile Safari/537.36',
      },
    ),
  );

  static String _abs(dynamic p) {
    final s = (p ?? '').toString();
    if (s.isEmpty) return '';
    return s.startsWith('http') ? s : 'https://www.tikwm.com$s';
  }

  /// Ambil info video (tanpa watermark) dari link TikTok.
  static Future<TikInfo> fetch(String link, {int retry = 1}) async {
    final Response<dynamic> res;
    try {
      res = await _dio.post<dynamic>(
        'https://www.tikwm.com/api/',
        data: {'url': link, 'hd': '1'},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
    } on DioException {
      throw TikException('err_network');
    }

    final raw = res.data;
    final Map<String, dynamic> j = raw is String
        ? jsonDecode(raw) as Map<String, dynamic>
        : Map<String, dynamic>.from(raw as Map);

    if (j['code'] != 0 || j['data'] == null) {
      final msg = '${j['msg'] ?? ''}'.toLowerCase();
      if (msg.contains('limit')) {
        if (retry > 0) {
          await Future.delayed(const Duration(milliseconds: 1500));
          return fetch(link, retry: retry - 1);
        }
        throw TikException('err_busy');
      }
      throw TikException('err_notfound');
    }

    final d = Map<String, dynamic>.from(j['data'] as Map);
    final a = Map<String, dynamic>.from((d['author'] ?? {}) as Map);
    final mi = Map<String, dynamic>.from((d['music_info'] ?? {}) as Map);
    final play = _abs(d['play']);
    final hd = _abs(d['hdplay']);
    final music = _abs(d['music'] ?? mi['play']);

    return TikInfo(
      id: '${d['id'] ?? DateTime.now().millisecondsSinceEpoch}',
      title: '${d['title'] ?? ''}'.trim(),
      author: '${a['nickname'] ?? a['unique_id'] ?? 'TikTok'}',
      avatar: _abs(a['avatar']),
      cover: _abs(d['cover']),
      play: play,
      hdplay: hd == play ? '' : hd,
      music: music,
      musicTitle: '${mi['title'] ?? ''}'.trim(),
      musicAuthor: '${mi['author'] ?? ''}'.trim(),
      duration: int.tryParse('${d['duration'] ?? 0}') ?? 0,
    );
  }

  static Future<String> _toTemp(
    String url,
    String fileName,
    void Function(double) onProgress,
  ) async {
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/$fileName';
    try {
      await _dio.download(
        url,
        path,
        onReceiveProgress: (r, t) {
          if (t > 0) onProgress((r / t).clamp(0, 1).toDouble());
        },
      );
    } on DioException {
      throw TikException('err_network');
    }
    return path;
  }

  /// Unduh video lalu simpan ke Galeri (album "TikDL").
  static Future<void> saveVideo(
    String url,
    String fileName,
    void Function(double) onProgress,
  ) async {
    if (!await Gal.hasAccess(toAlbum: true)) {
      final ok = await Gal.requestAccess(toAlbum: true);
      if (!ok) throw TikException('err_perm');
    }
    final path = await _toTemp(url, fileName, onProgress);
    await Gal.putVideo(path, album: 'TikDL');
    try {
      await File(path).delete();
    } catch (_) {}
  }

  /// Unduh musik lalu minta pengguna memilih lokasi simpan.
  /// Mengembalikan false bila pengguna membatalkan.
  static Future<bool> saveAudio(
    String url,
    String fileName,
    void Function(double) onProgress,
  ) async {
    final path = await _toTemp(url, fileName, onProgress);
    final saved = await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(sourceFilePath: path, fileName: fileName),
    );
    try {
      await File(path).delete();
    } catch (_) {}
    return saved != null;
  }
}

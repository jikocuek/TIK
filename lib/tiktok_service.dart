import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

class TikInfo {
  TikInfo({
    required this.id,
    required this.title,
    required this.author,
    required this.avatar,
    required this.cover,
    required this.play,
    required this.hdplay,
    required this.duration,
  });

  final String id;
  final String title;
  final String author;
  final String avatar;
  final String cover;
  final String play;
  final String hdplay;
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
    final res = await _dio.post<dynamic>(
      'https://www.tikwm.com/api/',
      data: {'url': link, 'hd': '1'},
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    final raw = res.data;
    final Map<String, dynamic> j = raw is String
        ? jsonDecode(raw) as Map<String, dynamic>
        : Map<String, dynamic>.from(raw as Map);

    if (j['code'] != 0) {
      final msg = '${j['msg'] ?? 'Video tidak ditemukan'}';
      if (retry > 0 && msg.toLowerCase().contains('limit')) {
        await Future.delayed(const Duration(milliseconds: 1500));
        return fetch(link, retry: retry - 1);
      }
      throw Exception(msg);
    }

    final d = Map<String, dynamic>.from(j['data'] as Map);
    final a = Map<String, dynamic>.from((d['author'] ?? {}) as Map);
    final play = _abs(d['play']);
    final hd = _abs(d['hdplay']);

    return TikInfo(
      id: '${d['id'] ?? DateTime.now().millisecondsSinceEpoch}',
      title: '${d['title'] ?? ''}'.trim(),
      author: '${a['nickname'] ?? a['unique_id'] ?? 'TikTok'}',
      avatar: _abs(a['avatar']),
      cover: _abs(d['cover']),
      play: play,
      hdplay: hd == play ? '' : hd,
      duration: int.tryParse('${d['duration'] ?? 0}') ?? 0,
    );
  }

  /// Unduh video lalu simpan ke Galeri (album "TikDL").
  static Future<void> saveToGallery(
    String url,
    String fileName,
    void Function(double) onProgress,
  ) async {
    if (!await Gal.hasAccess(toAlbum: true)) {
      final ok = await Gal.requestAccess(toAlbum: true);
      if (!ok) throw Exception('Izin galeri ditolak');
    }
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/$fileName';
    await _dio.download(
      url,
      path,
      onReceiveProgress: (r, t) {
        if (t > 0) onProgress((r / t).clamp(0, 1).toDouble());
      },
    );
    await Gal.putVideo(path, album: 'TikDL');
    try {
      await File(path).delete();
    } catch (_) {}
  }
}

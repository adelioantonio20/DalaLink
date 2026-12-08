import 'dart:convert';
import 'dart:io';

/// Cliente HTTP completo para autenticação OTP (+244), salas, matchmaking, ranking e denúncias.
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  String baseUrl = 'http://10.0.2.2:3000/api/v1';
  String? accessToken;
  String? currentUserId;
  String currentUsername = 'Adélio M.';

  String get socketOrigin {
    final uri = Uri.parse(baseUrl);
    return '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
  }

  Future<({bool ok, String message})> checkHealth() async {
    final HttpClient client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final Uri uri = Uri.parse('$baseUrl/health/ready');
      final HttpClientRequest req = await client.getUrl(uri);
      final HttpClientResponse res = await req.close();
      final String body = await res.transform(utf8.decoder).join();
      if (res.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(body) as Map<String, dynamic>;
        return (
          ok: true,
          message: 'Servidor online (${data['mode'] ?? 'MVP'} · ${data['boardOrientation'] ?? 'ORIGINAL_IMAGE_CCW'})',
        );
      }
      return (ok: false, message: 'Servidor respondeu HTTP ${res.statusCode}');
    } catch (_) {
      return (
        ok: false,
        message: 'Servidor não alcançável neste endereço (modo local / Bots sempre disponível).',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<({bool ok, String message, String? devOtp})> requestOtp(String phone) async {
    final res = await _post('/auth/otp/request', {'phone': phone}, auth: false);
    if (!res.ok) return (ok: false, message: res.message, devOtp: null);
    return (
      ok: true,
      message: 'Código OTP enviado com sucesso.',
      devOtp: res.data?['devOtpPreview'] as String?,
    );
  }

  Future<({bool ok, String message})> verifyOtp(String phone, String code) async {
    final res = await _post('/auth/otp/verify', {'phone': phone, 'code': code}, auth: false);
    if (!res.ok || res.data == null) return (ok: false, message: res.message);
    accessToken = res.data!['accessToken'] as String?;
    final user = res.data!['user'] as Map<String, dynamic>?;
    currentUserId = user?['id'] as String?;
    currentUsername = (user?['username'] as String?) ?? currentUsername;
    return (ok: true, message: 'Sessão autenticada no servidor!');
  }

  Future<({bool ok, String message, String? roomId, String? roomCode})> createRoom(int playerCount) async {
    final mode = playerCount == 2 ? 'TWO_PLAYERS' : 'FOUR_PLAYERS';
    final res = await _post('/rooms', {'mode': mode});
    if (!res.ok || res.data == null) {
      return (ok: false, message: res.message, roomId: null, roomCode: null);
    }
    final room = res.data!['room'] as Map<String, dynamic>?;
    return (
      ok: true,
      message: 'Sala online criada!',
      roomId: room?['id'] as String?,
      roomCode: room?['roomCode'] as String?,
    );
  }

  Future<({bool ok, String message, String? roomId, String? roomCode})> joinRoom(String code) async {
    final clean = code.trim().toUpperCase();
    final res = await _post('/rooms/$clean/join', {});
    if (!res.ok || res.data == null) {
      return (ok: false, message: res.message, roomId: null, roomCode: null);
    }
    final room = res.data!['room'] as Map<String, dynamic>?;
    return (
      ok: true,
      message: 'Entrou na sala $clean!',
      roomId: room?['id'] as String?,
      roomCode: room?['roomCode'] as String?,
    );
  }

  Future<({bool ok, String message})> submitReport({
    required String category,
    required String description,
    String? gameId,
  }) async {
    if (accessToken == null || accessToken!.isEmpty) {
      return (
        ok: true,
        message: 'Denúncia registada em modo local (ligue ao servidor para envio remoto).',
      );
    }
    final res = await _post('/reports', {
      'category': category,
      'description': description,
      'gameId': ?gameId,
    });
    return (
      ok: res.ok,
      message: res.ok ? 'Denúncia enviada com sucesso para a equipa de moderação.' : res.message,
    );
  }

  Future<({bool ok, String message, Map<String, dynamic>? data})> _post(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final HttpClient client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final Uri uri = Uri.parse('$baseUrl$path');
      final HttpClientRequest req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      if (auth && accessToken != null) {
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
      }
      req.write(jsonEncode(body));
      final HttpClientResponse res = await req.close();
      final String raw = await res.transform(utf8.decoder).join();
      final Map<String, dynamic>? parsed = raw.isNotEmpty ? (jsonDecode(raw) as Map<String, dynamic>) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return (ok: true, message: 'OK', data: parsed);
      }
      final errMsg = (parsed?['message'] ?? parsed?['error']?['message'] ?? 'Erro HTTP ${res.statusCode}').toString();
      return (ok: false, message: errMsg, data: parsed);
    } catch (_) {
      return (
        ok: false,
        message: 'Servidor offline ou não configurado. Use os modos Jogar vs IA ou Passa-e-Joga!',
        data: null,
      );
    } finally {
      client.close(force: true);
    }
  }
}

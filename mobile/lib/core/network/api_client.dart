import 'dart:convert';
import 'dart:io';

/// Cliente HTTP leve (sem dependências externas pesadas) para comunicação com o backend NestJS.
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  String baseUrl = 'http://10.0.2.2:3000/api/v1';
  String? accessToken;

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
        message: 'Sem servidor configurado neste endereço (modo demonstração local activo).',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<({bool ok, String message})> submitReport({
    required String category,
    required String description,
    String? gameId,
  }) async {
    if (accessToken == null || accessToken!.isEmpty) {
      return (
        ok: true,
        message: 'Denúncia registada em modo demonstração local (ligue ao servidor para envio remoto).',
      );
    }

    final HttpClient client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final Uri uri = Uri.parse('$baseUrl/reports');
      final HttpClientRequest req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
      req.write(jsonEncode({
        'category': category,
        'description': description,
        'gameId': ?gameId,
      }));
      final HttpClientResponse res = await req.close();
      if (res.statusCode == 201 || res.statusCode == 200) {
        return (ok: true, message: 'Denúncia enviada com sucesso para a equipa de moderação.');
      }
      return (ok: false, message: 'Falha ao enviar denúncia (HTTP ${res.statusCode}).');
    } catch (_) {
      return (ok: false, message: 'Sem ligação ao servidor. Tente novamente mais tarde.');
    } finally {
      client.close(force: true);
    }
  }
}

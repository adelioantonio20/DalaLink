import 'dart:convert';
import 'dart:io';

/// Cliente HTTP leve (sem dependências externas pesadas) para comunicação com o backend NestJS.
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  String baseUrl = 'http://10.0.2.2:3000/api/v1';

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
}

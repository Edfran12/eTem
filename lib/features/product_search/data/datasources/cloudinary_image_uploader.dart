import 'dart:convert';

import 'package:http/http.dart' as http;

class CloudinaryUploadResult {
  const CloudinaryUploadResult({
    required this.secureUrl,
    required this.publicId,
    this.format,
    this.bytes,
  });

  final String secureUrl;
  final String publicId;
  final String? format;
  final int? bytes;
}

class CloudinaryImageUploader {
  CloudinaryImageUploader._();

  static const _cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'drr6xwcdk',
  );
  static const _uploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: 'etem26',
  );

  /// Realiza o upload de imagem para o Cloudinary em modo Unsigned
  /// Suporta organização em pastas estruturadas (ex: etem/banners/{userId})
  static Future<CloudinaryUploadResult> upload({
    required List<int> bytes,
    String? folder,
    List<String>? tags,
    String? fileName,
  }) async {
    if (_cloudName.isEmpty || _uploadPreset.isEmpty) {
      throw StateError(
        'Configure CLOUDINARY_CLOUD_NAME e CLOUDINARY_UPLOAD_PRESET '
        'para enviar imagens.',
      );
    }

    final effectiveFileName =
        fileName ?? 'img_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final request =
        http.MultipartRequest(
            'POST',
            Uri.https('api.cloudinary.com', '/v1_1/$_cloudName/image/upload'),
          )
          ..fields['upload_preset'] = _uploadPreset
          ..files.add(
            http.MultipartFile.fromBytes(
              'file',
              bytes,
              filename: effectiveFileName,
            ),
          );

    if (folder != null && folder.isNotEmpty) {
      request.fields['folder'] = folder;
    }

    if (tags != null && tags.isNotEmpty) {
      request.fields['tags'] = tags.join(',');
    }

    final client = http.Client();
    try {
      final streamedResponse = await client.send(request);
      final response = await http.Response.fromStream(streamedResponse);
      dynamic payload;
      try {
        payload = jsonDecode(response.body);
      } catch (_) {
        payload = null;
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final error = payload is Map<String, dynamic> ? payload['error'] : null;
        final message = error is Map<String, dynamic>
            ? error['message']?.toString()
            : (payload is Map<String, dynamic>
                ? payload['message']?.toString()
                : (response.body.isNotEmpty ? response.body : null));
        throw StateError(
          'Cloudinary recusou o envio: ${message ?? 'HTTP ${response.statusCode}'} '
          '(Conta/Cloud: "$_cloudName", Preset: "$_uploadPreset").',
        );
      }
      if (payload is! Map<String, dynamic> ||
          payload['secure_url'] is! String) {
        throw const FormatException(
          'Cloudinary não retornou o endereço seguro da imagem.',
        );
      }

      final secureUrl = payload['secure_url'] as String;
      final publicId = payload['public_id'] as String? ?? '';
      final format = payload['format'] as String?;
      final bytesCount = payload['bytes'] as int?;

      return CloudinaryUploadResult(
        secureUrl: secureUrl,
        publicId: publicId,
        format: format,
        bytes: bytesCount,
      );
    } finally {
      client.close();
    }
  }
}

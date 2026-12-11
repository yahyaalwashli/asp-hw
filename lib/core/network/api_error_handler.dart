import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final List<String> details;

  const ApiException({
    required this.message,
    this.statusCode,
    this.details = const [],
  });

  @override
  String toString() => message;
}

class ApiErrorHandler {
  ApiErrorHandler._();

  static ApiException handle(Object error) {
    if (error is ApiException) {
      return error;
    }

    if (error is DioException) {
      return _handleDioException(error);
    }

    return ApiException(message: 'حدث خطأ غير متوقع: $error');
  }

  static ApiException _handleDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return const ApiException(
          message: 'انتهت مهلة الاتصال بالخادم. تحقق من اتصال الإنترنت.',
        );
      case DioExceptionType.sendTimeout:
        return const ApiException(
          message: 'انتهت مهلة إرسال البيانات إلى الخادم.',
        );
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          message: 'استغرق الخادم وقتاً طويلاً للرد. حاول مجدداً.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          message: 'تعذر الاتصال بالخادم. تأكد من اتصالك بالإنترنت.',
        );
      case DioExceptionType.cancel:
        return const ApiException(
          message: 'تم إلغاء الطلب.',
        );
      case DioExceptionType.badCertificate:
        return const ApiException(
          message: 'مشكلة في شهادة الأمان الخاصة بالخادم.',
        );
      case DioExceptionType.badResponse:
        return _parseBadResponse(error.response);
      case DioExceptionType.transformTimeout:
        return const ApiException(
          message: 'انتهت مهلة معالجة البيانات.',
        );
      case DioExceptionType.unknown:
        return ApiException(
          message: error.message ?? 'حدث خطأ غير معروف في الشبكة.',
        );
    }
  }

  static ApiException _parseBadResponse(Response<dynamic>? response) {
    final statusCode = response?.statusCode;
    final data = response?.data;

    if (data is Map<String, dynamic>) {
      final extractedErrors = _extractValidationErrors(data['errors']);

      // ASP.NET Core ProblemDetails (detail / title) or custom { message }
      final detail = data['detail']?.toString();
      final message = data['message']?.toString();
      final title = data['title']?.toString();

      if (extractedErrors.isNotEmpty) {
        return ApiException(
          message: extractedErrors.join('\n'),
          statusCode: statusCode,
          details: extractedErrors,
        );
      }

      final primaryMessage = [detail, message, title].firstWhere(
        (value) => value != null && value.trim().isNotEmpty,
        orElse: () => _defaultStatusMessage(statusCode),
      )!;

      return ApiException(
        message: primaryMessage,
        statusCode: statusCode,
      );
    }

    if (data is String && data.trim().isNotEmpty) {
      return ApiException(
        message: data.trim(),
        statusCode: statusCode,
      );
    }

    return ApiException(
      message: _defaultStatusMessage(statusCode),
      statusCode: statusCode,
    );
  }

  static List<String> _extractValidationErrors(dynamic errors) {
    final messages = <String>[];

    if (errors is List) {
      for (final item in errors) {
        if (item != null && item.toString().trim().isNotEmpty) {
          messages.add(item.toString().trim());
        }
      }
    } else if (errors is Map) {
      // Standard ASP.NET Core ValidationProblemDetails: { "Field": ["err1", "err2"] }
      for (final entry in errors.entries) {
        final value = entry.value;
        if (value is List) {
          for (final msg in value) {
            if (msg != null && msg.toString().trim().isNotEmpty) {
              messages.add(msg.toString().trim());
            }
          }
        } else if (value != null && value.toString().trim().isNotEmpty) {
          messages.add(value.toString().trim());
        }
      }
    }

    return messages;
  }

  static String _defaultStatusMessage(int? statusCode) {
    return switch (statusCode) {
      400 => 'البيانات المدخلة غير صالحة.',
      401 => 'انتهت الجلسة أو بيانات الدخول غير صحيحة. يرجى تسجيل الدخول مجدداً.',
      403 => 'ليس لديك صلاحية للوصول إلى هذا المورد.',
      404 => 'العنصر المطلوب غير موجود.',
      409 => 'يوجد تعارض في البيانات المرسلة.',
      500 => 'حدث خطأ داخلي في الخادم. حاول لاحقاً.',
      _ => 'فشل الطلب برمز حالة (${statusCode ?? 'غير معروف'}).',
    };
  }
}

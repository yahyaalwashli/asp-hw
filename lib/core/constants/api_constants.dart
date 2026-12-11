class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'http://yahya-asp.runasp.net';

  static const String register = '/api/Auth/register';
  static const String login = '/api/Auth/login';
  static const String products = '/api/Products';

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 20);
}

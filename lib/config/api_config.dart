class ApiConfig {
  static const String baseUrl = 'https://web-production-e6e97.up.railway.app';
  static const String api = '$baseUrl/api';
  static const String login = '$api/auth/login/';
  static const String logout = '$api/auth/logout/';
  static const String me = '$api/auth/me/';
  static const String register = '$api/auth/users/';
  static const String users = '$api/auth/users/';
  static const String forgotPassword = '$api/auth/forgot-password/';
  static const String vehicles = '$api/vehicles/';
  static const String reservations = '$api/reservations/';
  static const String clients = '$api/clients/';
  static const String payments = '$api/payments/';
  static const String contracts = '$api/contracts/';
}

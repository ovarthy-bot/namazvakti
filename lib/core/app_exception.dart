/// Typed errors raised by the data layer so the UI can react precisely.
sealed class AppException implements Exception {
  const AppException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

/// No connection, DNS failure or timeout.
class NetworkException extends AppException {
  const NetworkException(super.message, [super.cause]);
}

/// Server answered with a non-200 status.
class ServerException extends AppException {
  const ServerException(this.statusCode, super.message, [super.cause]);

  final int statusCode;
}

/// Response was received but its shape or values were invalid.
class ParseException extends AppException {
  const ParseException(super.message, [super.cause]);
}

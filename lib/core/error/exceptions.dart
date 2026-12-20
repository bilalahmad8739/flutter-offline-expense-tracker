/// Thrown by the remote data source when the server can't be reached
/// or answers with an error.
class ServerException implements Exception {
  const ServerException([this.message]);

  final String? message;

  @override
  String toString() => 'ServerException: ${message ?? 'unknown error'}';
}

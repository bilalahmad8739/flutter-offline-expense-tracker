import 'package:equatable/equatable.dart';

class SyncResult extends Equatable {
  const SyncResult({this.pushed = 0, this.pulled = 0, this.failed = 0});

  /// Nothing happened because the device is offline.
  const SyncResult.offline()
      : pushed = 0,
        pulled = 0,
        failed = 0;

  /// Local changes sent to the server.
  final int pushed;

  /// Server changes saved on this device.
  final int pulled;

  /// Local changes that could not be sent and are still queued.
  final int failed;

  bool get hasFailures => failed > 0;

  @override
  List<Object?> get props => [pushed, pulled, failed];
}

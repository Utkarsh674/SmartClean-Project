enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
}

enum CleaningStatus {
  idle,
  cleaning,
  stopped,
  userDetected,
  obstacle,
}

extension CleaningStatusLabel on CleaningStatus {
  String get label {
    switch (this) {
      case CleaningStatus.idle:
        return '💤  Idle';
      case CleaningStatus.cleaning:
        return '✅  Cleaning Active';
      case CleaningStatus.stopped:
        return '⛔  Cleaning Stopped';
      case CleaningStatus.userDetected:
        return '⚠️  User Detected – Paused';
      case CleaningStatus.obstacle:
        return '⚠️  Obstacle Too Close – Paused';
    }
  }

  String get raw {
    switch (this) {
      case CleaningStatus.idle:
        return 'IDLE';
      case CleaningStatus.cleaning:
        return 'CLEANING';
      case CleaningStatus.stopped:
        return 'STOPPED';
      case CleaningStatus.userDetected:
        return 'USER_DETECTED';
      case CleaningStatus.obstacle:
        return 'OBSTACLE';
    }
  }

  static CleaningStatus fromString(String s) {
    switch (s.trim().toUpperCase()) {
      case 'CLEANING':
        return CleaningStatus.cleaning;
      case 'STOPPED':
        return CleaningStatus.stopped;
      case 'USER_DETECTED':
        return CleaningStatus.userDetected;
      case 'OBSTACLE':
        return CleaningStatus.obstacle;
      default:
        return CleaningStatus.idle;
    }
  }
}

const falseStartMaxMinutes = 30;
const sessionCapMinutes = 14 * 60;

sealed class SessionCheck {
  const SessionCheck();
}

class FalseStart extends SessionCheck {
  const FalseStart();
}

class OverlongSession extends SessionCheck {
  final DateTime suggestedEndUtc;
  const OverlongSession(this.suggestedEndUtc);
}

class SessionOk extends SessionCheck {
  const SessionOk();
}

SessionCheck checkNightSession({
  required DateTime startUtc,
  required DateTime endUtc,
}) {
  final minutes = endUtc.difference(startUtc).inMinutes;
  if (minutes < falseStartMaxMinutes) return const FalseStart();
  if (minutes > sessionCapMinutes) {
    return OverlongSession(
        startUtc.add(const Duration(minutes: sessionCapMinutes)));
  }
  return const SessionOk();
}

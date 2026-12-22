import 'dart:async';

import 'models.dart';

/// The latest value of three lists, once each has one.
Stream<R> combine3<A, B, C, R>(
  Stream<A> a,
  Stream<B> b,
  Stream<C> c,
  R Function(A, B, C) join,
) {
  late final StreamController<R> out;
  final subs = <StreamSubscription<void>>[];
  (A,)? va;
  (B,)? vb;
  (C,)? vc;
  void emit() {
    if ((va, vb, vc) case ((final a,), (final b,), (final c,))) {
      out.add(join(a, b, c));
    }
  }

  out = StreamController<R>(
    onListen: () => subs.addAll([
      a.listen((v) {
        va = (v,);
        emit();
      }, onError: out.addError),
      b.listen((v) {
        vb = (v,);
        emit();
      }, onError: out.addError),
      c.listen((v) {
        vc = (v,);
        emit();
      }, onError: out.addError),
    ]),
    onCancel: () async {
      for (final s in subs) {
        await s.cancel();
      }
    },
  );
  return out.stream;
}

/// What the ministry's server answers at /api/calendar, for the demo
/// backends: whom the head receives is not the business of the people
/// entrusted with protocol or speeches, who only see that time as taken.
List<SharedEvent> sharedCalendar(
  String hostId,
  Iterable<Appointment> appointments,
  Iterable<Meeting> meetings,
  Iterable<Speech> speeches, {
  required Set<Grant> grants,
  required DateTime from,
  required DateTime to,
  String? uid,
}) {
  final office = Office.fromHost(hostId);
  final writer = grants.contains(Grant(Permission.speeches, office));
  final protocol = grants.contains(Grant(Permission.protocol, office));
  final withSpeech = {for (final s in speeches) s.eventId};
  bool ofWriter(bool wanted, String id) =>
      writer && (wanted || withSpeech.contains(id));
  return [
    for (final a in appointments)
      if (a.hostId == hostId && a.status != AppointmentStatus.cancelled)
        if (SharedEvent.ofAppointment(
              a,
              editable:
                  protocol &&
                  a.isActive &&
                  !a.kind.isVisit &&
                  a.createdBy != null &&
                  a.createdBy == uid,
            )
            case final e)
          !a.kind.isVisit || ofWriter(a.speechWanted, a.id) ? e : e.busy,
    for (final m in meetings)
      if (m.hostId == hostId &&
          !m.cancelled &&
          !m.start.isBefore(from) &&
          m.start.isBefore(to))
        if (SharedEvent.ofMeeting(m) case final e)
          ofWriter(m.speechWanted, m.id) ? e : e.busy,
  ]..sort((a, b) => a.start.compareTo(b.start));
}

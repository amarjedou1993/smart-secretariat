import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/reception.dart' show minuteProvider, officeProvider;
import '../../app/speeches.dart';
import '../../core/office_text.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/ornaments.dart' show Reveal;
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../agenda/appointment_editor.dart';
import '../reception/reception_ui.dart';
import 'speeches_ui.dart';

/// The offices this page shows: one's own, or those one is entrusted with.
List<Office> _offices(WidgetRef ref, bool Function(Office) has) {
  final role = ref.watch(currentUserProvider).value?.role;
  if (role?.canManageAgenda ?? false) return [ref.watch(officeProvider)];
  return [
    for (final o in ref.watch(sharedOfficesProvider))
      if (has(o)) o,
  ];
}

/// A readable column, centred on wide windows.
class _Column extends StatelessWidget {
  const _Column({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.only(bottom: pageEndPadding(context)),
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, c) in children.indexed)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : Space.l),
                  child: Reveal(index: i, child: c),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// « Discours »: what is still to write, first; then what is ready to read.
class SpeechesScreen extends ConsumerWidget {
  const SpeechesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final offices = _offices(ref, (o) => ref.watch(readsSpeechesProvider(o)));
    return AppShell(
      location: '/speeches',
      title: l.navSpeeches,
      subtitle: offices.length == 1
          ? l.speechesSubtitle(headOf(l, offices.first))
          : null,
      child: _Column(
        children: [
          if (offices.isEmpty)
            EmptyState(
              icon: PhosphorIconsBold.microphoneStage,
              message: l.speechesNone,
              art: EmptyArt.night,
            ),
          for (final o in offices)
            _OfficeSpeeches(o, named: offices.length > 1),
        ],
      ),
    );
  }
}

class _OfficeSpeeches extends ConsumerWidget {
  const _OfficeSpeeches(this.office, {required this.named});
  final Office office;
  final bool named;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final events = ref.watch(upcomingEventsProvider(office));
    final all = ref.watch(speechEventsProvider(office));
    final todo = [
      for (final x in all)
        if (x.speech == null) x,
    ];
    final ready = [
      for (final x in all)
        if (x.speech != null) x,
    ];
    Widget section(
      String label,
      List<({SharedEvent event, Speech? speech})> list,
    ) => BoxSection(
      heading: SectionHeading(label: label, count: list.length),
      child: _ByDay(
        events: [for (final x in list) x.event],
        speechOf: {for (final x in list) x.event.id: ?x.speech},
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (named) ...[
          Text(headOf(l, office), style: text.headlineSmall),
          const SizedBox(height: Space.m),
        ],
        if (events.hasError && !events.hasValue)
          LoadError(
            onRetry: () => ref.invalidate(upcomingEventsProvider(office)),
          )
        else if (!events.hasValue)
          const SkeletonList(count: 3, height: 112)
        else if (all.isEmpty)
          EmptyState(
            icon: PhosphorIconsBold.microphoneStage,
            message: l.speechesNone,
            art: EmptyArt.night,
          )
        else ...[
          if (todo.isNotEmpty) section(l.speechesToCome, todo),
          if (todo.isNotEmpty && ready.isNotEmpty)
            const SizedBox(height: Space.l),
          if (ready.isNotEmpty) section(l.speechesReady, ready),
        ],
      ],
    );
  }
}

class _ByDay extends StatelessWidget {
  const _ByDay({required this.events, this.speechOf = const {}});
  final List<SharedEvent> events;
  final Map<String, Speech> speechOf;

  @override
  Widget build(BuildContext context) {
    final days = <DateTime, List<SharedEvent>>{};
    for (final e in events) {
      days.putIfAbsent(DateUtils.dateOnly(e.start), () => []).add(e);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, d) in days.keys.indexed) ...[
          EventDay(day: d, first: i == 0),
          for (final e in days[d]!)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: EventRow(
                event: e,
                speech: speechOf[e.id],
                onTap: () => showEventSheet(context, e),
              ),
            ),
        ],
      ],
    );
  }
}

/// « Programme »: the calendar of an office for the people entrusted with
/// its missions and protocol. They add events; the rest is « Occupé ».
class ProgrammeScreen extends ConsumerStatefulWidget {
  const ProgrammeScreen({super.key});

  @override
  ConsumerState<ProgrammeScreen> createState() => _ProgrammeScreenState();
}

class _ProgrammeScreenState extends ConsumerState<ProgrammeScreen> {
  Office? _picked;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final offices = _offices(ref, (o) => ref.watch(mayAddEventsProvider(o)));
    final office = offices.contains(_picked) ? _picked : offices.firstOrNull;
    final now = ref.watch(minuteProvider);
    final async = office == null
        ? null
        : ref.watch(upcomingEventsProvider(office));
    final events = [
      for (final e in async?.value ?? const <SharedEvent>[])
        if (e.end.isAfter(now)) e,
    ];
    final speeches = {
      if (office != null)
        for (final x in ref.watch(speechEventsProvider(office)))
          x.event.id: ?x.speech,
    };
    return AppShell(
      location: '/programme',
      title: office == null ? l.navAgenda : l.programmeOf(headOf(l, office)),
      actions: [
        if (office != null)
          PillButton(
            label: l.programmeAdd,
            icon: const Icon(PhosphorIconsBold.plus, size: 20),
            onPressed: () => showAppointmentEditor(
              context,
              start: DateTime(now.year, now.month, now.day + 1, 10),
              eventsFor: office,
            ),
          ),
      ],
      child: _Column(
        children: [
          if (offices.length > 1)
            Segmented<Office>(
              value: office!,
              segments: [for (final o in offices) Segment(o, headOf(l, o))],
              onChanged: (o) => setState(() => _picked = o),
            ),
          if (async != null && async.hasError && !async.hasValue)
            LoadError(
              onRetry: () => ref.invalidate(upcomingEventsProvider(office!)),
            )
          else if (async != null && !async.hasValue)
            const SkeletonList(count: 4, height: 96)
          else if (events.isEmpty)
            EmptyState(
              icon: PhosphorIconsBold.calendarBlank,
              message: l.programmeEmpty,
              art: EmptyArt.night,
            )
          else
            BoxSection(
              heading: SectionHeading(
                label: l.navAgenda,
                count: events.where((e) => !e.isBusyOnly).length,
              ),
              child: _ByDay(events: events, speechOf: speeches),
            ),
        ],
      ),
    );
  }
}

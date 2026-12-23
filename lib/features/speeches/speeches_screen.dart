import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/reception.dart' show minuteProvider, officeProvider;
import '../../app/speeches.dart';
import '../../core/office_text.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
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

/// A readable column, under the title.
class _Column extends StatelessWidget {
  const _Column({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => PageListView(
    padding: EdgeInsets.only(bottom: pageEndPadding(context)),
    children: [
      Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, c) in children.indexed)
                Padding(
                  padding: EdgeInsets.only(
                    top: i == 0 ? 0 : sectionGap(context),
                  ),
                  child: c,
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
              roomy: true,
              deep: true,
              icon: AppIcons.microphoneStage,
              message: l.speechesNone,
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
      BoxTone tone,
      IconData icon,
    ) => BoxSection(
      heading: SectionHeading(
        label: label,
        count: list.length,
        tone: tone,
        icon: icon,
      ),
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
            roomy: true,
            deep: true,
            icon: AppIcons.microphoneStage,
            message: l.speechesNone,
          )
        else ...[
          LayoutBuilder(
            builder: (context, box) {
              final parts = [
                if (todo.isNotEmpty)
                  section(
                    l.speechesToCome,
                    todo,
                    BoxTone.instructions,
                    AppIconsFill.microphoneStage,
                  ),
                if (ready.isNotEmpty)
                  section(
                    l.speechesReady,
                    ready,
                    BoxTone.done,
                    AppIconsFill.checkCircle,
                  ),
              ];
              if (box.maxWidth >= 760 && parts.length > 1) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: parts.first),
                    const SizedBox(width: Space.l),
                    Expanded(child: parts.last),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: sectionGap(context),
                children: parts,
              );
            },
          ),
        ],
      ],
    );
  }
}

class _ByDay extends StatelessWidget {
  const _ByDay({
    required this.events,
    this.speechOf = const {},
    this.speechKnown = true,
  });
  final List<SharedEvent> events;
  final Map<String, Speech> speechOf;
  final bool speechKnown;

  /// The hours taken one after the other are one line.
  static List<List<SharedEvent>> _runs(List<SharedEvent> day) {
    final out = <List<SharedEvent>>[];
    for (final e in day) {
      if (e.isBusyOnly && out.isNotEmpty && out.last.last.isBusyOnly) {
        out.last.add(e);
      } else {
        out.add([e]);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final days = <DateTime, List<SharedEvent>>{};
    for (final e in events) {
      days.putIfAbsent(DateUtils.dateOnly(e.start), () => []).add(e);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, (d, runs)) in [
          for (final d in days.keys) (d, _runs(days[d]!)),
        ].indexed) ...[
          EventDay(day: d, first: i == 0),
          // The day's box, one line an event.
          Container(
            decoration: cardDecoration(context),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (n, run) in runs.indexed)
                  Hairline(
                    shown: n > 0,
                    child: run.first.isBusyOnly
                        ? BusyRow(
                            events: run,
                            over: n > 0,
                            under: n < runs.length - 1,
                          )
                        : EventRow(
                            over: n > 0,
                            under: n < runs.length - 1,
                            event: run.first,
                            speech: speechOf[run.first.id],
                            speechKnown: speechKnown,
                            onTap: () => showEventSheet(context, run.first),
                          ),
                  ),
              ],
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
            icon: const Icon(AppIcons.plus, size: 20),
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
              roomy: true,
              icon: AppIcons.calendarBlank,
              message: l.programmeEmpty,
            )
          else
            BoxSection(
              heading: SectionHeading(
                tone: BoxTone.agenda,
                icon: AppIconsFill.calendarBlank,
                label: l.navAgenda,
                count: events.where((e) => !e.isBusyOnly).length,
              ),
              child: _ByDay(
                events: events,
                speechOf: speeches,
                speechKnown: ref.watch(readsSpeechesProvider(office!)),
              ),
            ),
        ],
      ),
    );
  }
}

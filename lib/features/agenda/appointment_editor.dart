import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/phosphor.dart';

import '../../app/admin.dart' show moduleOnProvider;
import '../../app/reception.dart';
import '../../app/speeches.dart' show upcomingEventsProvider;
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../data/repositories.dart' show ServerFailure;
import '../../l10n/app_localizations.dart';

import 'package:flutter/services.dart';

import '../protocol/protocol_ui.dart';
import '../reception/reception_ui.dart';
import '../../core/widgets/modal.dart';

/// Creates an appointment at [start], or edits [existing]. Returns the saved
/// appointment, or null when cancelled.
///
/// [eventsFor]: a member of staff entrusted with the missions and protocol
/// of that office. They add events, never visits.
Future<Appointment?> showAppointmentEditor(
  BuildContext context, {
  Appointment? existing,
  DateTime? start,
  Visit? fromVisit,
  Office? eventsFor,
}) => showAppDialog<Appointment>(
  context: context,
  builder: (_) => _AppointmentEditor(
    existing: existing,
    start: start ?? existing?.start ?? DateTime.now(),
    fromVisit: fromVisit,
    eventsFor: eventsFor,
  ),
);

class _AppointmentEditor extends ConsumerStatefulWidget {
  const _AppointmentEditor({
    required this.existing,
    required this.start,
    required this.fromVisit,
    this.eventsFor,
  });

  final Appointment? existing;
  final DateTime start;
  final Visit? fromVisit;
  final Office? eventsFor;

  @override
  ConsumerState<_AppointmentEditor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_AppointmentEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.existing?.visitorName ?? widget.fromVisit?.visitorName,
  );
  late final _org = TextEditingController(
    text: widget.existing?.organisation ?? widget.fromVisit?.organisation,
  );
  late final _subject = TextEditingController(
    text: widget.existing?.subject ?? widget.fromVisit?.purpose,
  );
  late final TextEditingController _location;
  late final _detail = TextEditingController(
    text: widget.existing?.categoryDetail ?? widget.fromVisit?.categoryDetail,
  );
  late final _notes = TextEditingController(text: widget.existing?.notes);
  late EventKind _kind =
      widget.existing?.kind ??
      (widget.eventsFor == null ? EventKind.visit : EventKind.mission);
  late bool _urgent =
      widget.existing?.urgent ?? widget.fromVisit?.urgent ?? false;
  late bool _speech = widget.existing?.speechWanted ?? false;
  bool get _visit => _kind.isVisit;
  bool get _detailWanted =>
      _visit &&
      (ref.read(visitorCategoryMapProvider)[_category]?.needsDetail ?? false);
  late String? _category =
      widget.existing?.categoryId ?? widget.fromVisit?.categoryId;
  late DateTime _start = widget.start;
  late int _minutes = widget.existing?.minutes ?? 30;

  /// New appointments only: 'none', 'daily' (working days) or 'weekly',
  /// and how many times in all.
  String _repeat = 'none';
  int _times = 4;

  /// Editing one appointment of a series: also change the later ones.
  bool _wholeSeries = false;
  late bool _onWall = widget.existing?.onWall ?? false;
  bool _saving = false;
  bool _categoryError = false;

  static const _durations = [15, 30, 45, 60, 90];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _locationInit();
  }

  bool _locInit = false;
  void _locationInit() {
    if (_locInit) return;
    _locInit = true;
    _location = TextEditingController(
      text:
          widget.existing?.location ??
          (_visit ? AppLocalizations.of(context).defaultLocation : ''),
    );
  }

  @override
  void dispose() {
    for (final c in [_name, _org, _subject, _location, _detail, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final valid = _form.currentState!.validate();
    setState(() => _categoryError = _visit && _category == null);
    if (!valid || _categoryError) return;
    // The Friday prayer stays free: the note under the time says why.
    if (prayerClashText(ref, context, _start, _minutes) != null) {
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() => _saving = true);
    final service = ref.read(receptionProvider);
    final base = widget.existing;
    final a = Appointment(
      id: base?.id ?? '',
      hostId:
          base?.hostId ?? widget.eventsFor?.hostId ?? ref.read(hostIdProvider),
      visitorName: _name.text.trim(),
      organisation: !_visit || _org.text.trim().isEmpty
          ? null
          : _org.text.trim(),
      categoryId: _visit ? _category! : '',
      subject: _subject.text.trim().isEmpty ? null : _subject.text.trim(),
      location: _location.text.trim().isEmpty ? null : _location.text.trim(),
      start: _start,
      minutes: _minutes,
      status: base?.status ?? AppointmentStatus.scheduled,
      rescheduledFrom: base?.rescheduledFrom,
      createdBy: base?.createdBy,
      onWall: _visit && _onWall,
      seriesId: base?.seriesId,
      version: base?.version,
      categoryDetail: _detailWanted ? _detail.text.trim() : null,
      kind: _kind,
      urgent: _urgent,
      speechWanted: !_visit && _speech,
      notes: _visit || _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );
    final Appointment saved;
    final Future<Appointment> work;
    work = () async {
      if (widget.fromVisit != null) {
        final done = await service.saveAppointment(a);
        await service.leave(widget.fromVisit!);
        return done;
      } else if (base != null && base.start != _start) {
        // Moving an existing appointment goes through "reschedule", so the
        // previous time is kept and the secretariat told when needed.
        final kept = await service.saveAppointment(
          a.copyWith(start: base.start),
        );
        await service.reschedule(kept, _start);
        return kept.copyWith(start: _start);
      } else {
        if (_repeat == 'none') return service.saveAppointment(a);
        // Working days skip the weekend.
        final starts = [_start];
        var at = _start;
        for (var n = 1; n < _times; n++) {
          do {
            at = at.add(Duration(days: _repeat == 'weekly' ? 7 : 1));
          } while (_repeat == 'daily' &&
              (at.weekday == DateTime.saturday ||
                  at.weekday == DateTime.sunday));
          starts.add(at);
        }
        return service.saveSeries(a, starts);
      }
    }();
    try {
      // A write the server never confirms (no connection to it) must not
      // look saved either: it would vanish on refresh.
      saved = await work.timeout(const Duration(seconds: 15));
      if (_wholeSeries && saved.seriesId != null) {
        await service.updateSeries(saved, await service.seriesOf(saved));
      }
    } on Object catch (e) {
      // Refused by the server (rules, connection): say so, keep the form,
      // never let the appointment look saved and vanish on refresh.
      if (!mounted) return;
      setState(() => _saving = false);
      if (e is ServerFailure) {
        toast(context, refusalText(AppLocalizations.of(context), e));
        return;
      }
      final code = e is TimeoutException
          ? 'timeout'
          : RegExp(r'\[([\w/-]+)\]').firstMatch('$e')?.group(1) ?? '$e';
      toast(
        context,
        AppLocalizations.of(context).appointmentSaveFailed(
          code.length > 60 ? code.substring(0, 60) : code,
        ),
      );
      return;
    }
    if (!mounted) return;
    if (_repeat != 'none') {
      toast(context, AppLocalizations.of(context).repeatCreated(_times));
    }
    Navigator.of(context).pop(saved);
  }

  void _chooseKind(EventKind k) => setState(() {
    final office = AppLocalizations.of(context).defaultLocation;
    // The usual room is right for a visit only.
    if (_kind.isVisit && !k.isVisit && _location.text == office) {
      _location.clear();
    } else if (!_kind.isVisit && k.isVisit && _location.text.isEmpty) {
      _location.text = office;
    }
    _kind = k;
    if (!k.isVisit) _repeat = 'none';
  });

  Widget _chip(String label, bool on, VoidCallback onTap) => ChoiceChip(
    label: Text(label),
    selected: on,
    onSelected: (_) => onTap(),
    showCheckmark: false,
    selectedColor: Palette.selected,
    side: BorderSide(color: on ? Palette.gold : Palette.line),
    labelStyle: TextStyle(color: on ? Palette.gold : Palette.text),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final categories = ref.watch(visitorCategoriesProvider).value ?? const [];
    final title = widget.fromVisit != null
        ? l.giveAppointment
        : _visit
        ? (widget.existing == null ? l.newAppointment : l.editAppointment)
        : (widget.existing == null ? l.eventNew : l.eventEdit);

    return FormDialog(
      title: title,
      icon: PhosphorIconsBold.calendarDots,
      maxWidth: 620,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          height: 46,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.save,
          height: 46,
          onPressed: _saving ? null : _save,
        ),
      ],
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.fromVisit == null) ...[
              Text(l.kindLabel, style: text.labelMedium),
              const SizedBox(height: Space.s),
              Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  for (final k in EventKind.values)
                    if (!k.isVisit || widget.eventsFor == null)
                      ChoiceChip(
                        avatar: Icon(
                          eventKindIcon(k),
                          size: 16,
                          color: _kind == k ? Palette.gold : Palette.muted,
                        ),
                        label: Text(eventKindName(l, k)),
                        selected: _kind == k,
                        onSelected: (_) => _chooseKind(k),
                        showCheckmark: false,
                        selectedColor: Palette.selected,
                        side: BorderSide(
                          color: _kind == k ? Palette.gold : Palette.line,
                        ),
                        labelStyle: TextStyle(
                          color: _kind == k ? Palette.gold : Palette.text,
                        ),
                      ),
                ],
              ),
              const SizedBox(height: Space.l),
            ],
            TextFormField(
              controller: _name,
              autofocus: widget.existing == null && widget.fromVisit == null,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: _visit ? l.visitorNameLabel : l.eventTitleLabel,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? (_visit ? l.errVisitorName : l.errEventTitle)
                  : null,
            ),
            if (_visit) ...[
              const SizedBox(height: Space.m),
              TextFormField(
                controller: _org,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l.organisationLabel),
              ),
              const SizedBox(height: Space.l),
              Text(l.visitorCategoryLabel, style: text.labelMedium),
              const SizedBox(height: Space.s),
              CategoryChoice(
                categories: categories,
                selected: _category,
                error: _categoryError,
                onSelected: (id) => setState(() {
                  _category = id;
                  _categoryError = false;
                }),
              ),
              if (_detailWanted) CategoryDetailField(controller: _detail),
            ],
            const SizedBox(height: Space.l),
            UrgencyChoice(
              urgent: _urgent,
              onChanged: (v) => setState(() => _urgent = v),
            ),
            const SizedBox(height: Space.l),
            _DateTimeField(
              value: _start,
              onTap: () async {
                final t = await pickDateTime(context, initial: _start);
                if (t != null) setState(() => _start = t);
              },
            ),
            ProtocolTimeNote(start: _start, minutes: _minutes),
            ConflictNote(
              start: _start,
              minutes: _minutes,
              exceptId: widget.existing?.id,
              office: widget.eventsFor,
            ),
            const SizedBox(height: Space.m),
            Text(l.durationLabel, style: text.labelMedium),
            const SizedBox(height: Space.s),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                for (final m in _durations)
                  ChoiceChip(
                    label: Text(duration(l, Duration(minutes: m))),
                    selected: _minutes == m,
                    onSelected: (_) => setState(() => _minutes = m),
                    showCheckmark: false,
                    selectedColor: Palette.selected,
                    side: BorderSide(
                      color: _minutes == m ? Palette.gold : Palette.line,
                    ),
                    labelStyle: TextStyle(
                      color: _minutes == m ? Palette.gold : Palette.text,
                    ),
                  ),
              ],
            ),
            if (widget.existing?.seriesId != null) ...[
              const SizedBox(height: Space.s),
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _wholeSeries,
                  onChanged: (v) => setState(() => _wholeSeries = v),
                  secondary: Icon(
                    PhosphorIconsBold.repeat,
                    color: Palette.text,
                  ),
                  title: Text(l.seriesApplyAll, style: text.titleSmall),
                  subtitle: Text(l.seriesApplyAllHint, style: text.bodySmall),
                ),
              ),
            ],
            if (widget.existing == null &&
                widget.fromVisit == null &&
                _visit) ...[
              const SizedBox(height: Space.m),
              Text(l.repeatLabel, style: text.labelMedium),
              const SizedBox(height: Space.s),
              Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  for (final (k, label) in [
                    ('none', l.repeatNone),
                    ('daily', l.repeatDaily),
                    ('weekly', l.repeatWeekly),
                  ])
                    _chip(
                      label,
                      _repeat == k,
                      () => setState(() => _repeat = k),
                    ),
                ],
              ),
              if (_repeat != 'none') ...[
                const SizedBox(height: Space.s),
                Wrap(
                  spacing: Space.s,
                  runSpacing: Space.s,
                  children: [
                    for (final n in const [2, 4, 8, 12])
                      _chip(
                        l.repeatTimes(n),
                        _times == n,
                        () => setState(() => _times = n),
                      ),
                  ],
                ),
              ],
            ],
            const SizedBox(height: Space.l),
            TextFormField(
              controller: _subject,
              maxLines: 2,
              minLines: 1,
              decoration: InputDecoration(labelText: l.subjectLabel),
            ),
            const SizedBox(height: Space.m),
            TextFormField(
              controller: _location,
              decoration: InputDecoration(
                labelText: l.locationLabel,
                prefixIcon: const Icon(PhosphorIconsBold.mapPin, size: 20),
              ),
            ),
            if (!_visit) ...[
              const SizedBox(height: Space.m),
              TextFormField(
                controller: _notes,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(labelText: l.eventNotesLabel),
              ),
              if (ref.watch(moduleOnProvider(AppModule.speeches))) ...[
                const SizedBox(height: Space.s),
                SpeechWantedSwitch(
                  value: _speech,
                  onChanged: (v) => setState(() => _speech = v),
                ),
              ],
            ],
            if (_visit && ref.watch(moduleOnProvider(AppModule.wall))) ...[
              const SizedBox(height: Space.s),
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _onWall,
                  onChanged: (v) => setState(() => _onWall = v),
                  secondary: Icon(
                    PhosphorIconsBold.television,
                    color: Palette.gold,
                  ),
                  title: Text(l.wallShow, style: text.titleSmall),
                  subtitle: Text(l.wallShowHint, style: text.bodySmall),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DateTimeField extends StatelessWidget {
  const _DateTimeField({required this.value, required this.onTap});
  final DateTime value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.field),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: '${l.dateLabel} · ${l.timeLabel}',
          prefixIcon: const Icon(PhosphorIconsBold.calendarBlank, size: 20),
          suffixIcon: Icon(PhosphorIconsBold.caretDown, color: Palette.muted),
        ),
        child: Text(dayAndTime(context, value)),
      ),
    );
  }
}

/// Visitor categories as coloured chips, highest priority first.
class CategoryChoice extends StatelessWidget {
  const CategoryChoice({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelected,
    this.error = false,
  });

  final List<VisitorCategory> categories;
  final String? selected;
  final ValueChanged<String> onSelected;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            for (final c in categories)
              Builder(
                builder: (context) {
                  final on = c.id == selected;
                  final color = categoryColor(c);
                  return ChoiceChip(
                    avatar: Icon(categoryIcon(c), size: 16, color: color),
                    label: Text(categoryName(context, c)),
                    selected: on,
                    onSelected: (_) => onSelected(c.id),
                    showCheckmark: false,
                    selectedColor: color.withValues(alpha: .18),
                    backgroundColor: Palette.surface,
                    side: BorderSide(
                      color: on
                          ? color
                          : (error ? Palette.alert : Palette.line),
                      width: on ? 1.4 : 1,
                    ),
                    labelStyle: TextStyle(
                      color: on ? color : Palette.text,
                      fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                    ),
                  );
                },
              ),
          ],
        ),
        if (error)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Text(
              l.chooseCategory,
              style: TextStyle(color: Palette.alert, fontSize: 13),
            ),
          ),
      ],
    );
  }
}

/// « Discours attendu »: the writer is expected to send a speech.
class SpeechWantedSwitch extends StatelessWidget {
  const SpeechWantedSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Material(
      type: MaterialType.transparency,
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: value,
        onChanged: onChanged,
        secondary: Icon(PhosphorIconsBold.microphoneStage, color: Palette.gold),
        title: Text(l.speechWanted, style: text.titleSmall),
        subtitle: Text(l.speechWantedHint, style: text.bodySmall),
      ),
    );
  }
}

/// Warns, without blocking, when the chosen time overlaps another
/// appointment of the same agenda: « Chevauche S.E. l'Ambassadeur (09:00 –
/// 09:45) ».
class ConflictNote extends ConsumerWidget {
  const ConflictNote({
    super.key,
    required this.start,
    required this.minutes,
    this.exceptId,
    this.office,
  });

  final DateTime start;
  final int minutes;
  final String? exceptId;

  /// Set for staff who see this calendar from outside the office: some of
  /// it is only « Occupé » to them.
  final Office? office;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final end = start.add(Duration(minutes: minutes));
    // No name: someone else's appointment, only « Occupé » here.
    final (String?, DateTime, DateTime)? clash;
    if (office case final o?) {
      clash = [
        for (final e
            in ref.watch(upcomingEventsProvider(o)).value ??
                const <SharedEvent>[])
          if (e.id != exceptId && e.start.isBefore(end) && e.end.isAfter(start))
            (e.title, e.start, e.end),
      ].firstOrNull;
    } else {
      clash = [
        for (final a
            in ref.watch(weekAgendaProvider(mondayOf(start))).value ??
                const <Appointment>[])
          if (a.id != exceptId &&
              a.status != AppointmentStatus.cancelled &&
              a.start.isBefore(end) &&
              a.end.isAfter(start))
            (a.visitorName, a.start, a.end),
      ].firstOrNull;
    }
    if (clash == null) return const SizedBox.shrink();
    final range = hmRange(context, clash.$2, clash.$3);
    final name = clash.$1;
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(Space.sm),
          decoration: BoxDecoration(
            color: Palette.soft(Palette.accent),
            borderRadius: BorderRadius.circular(Radii.field),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(PhosphorIconsBold.warning, size: 18, color: Palette.accent),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  name == null
                      ? l.agendaConflictBusy(range)
                      : l.agendaConflict(isolate(name), range),
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Palette.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

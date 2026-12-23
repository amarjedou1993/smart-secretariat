import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../app/speeches.dart';
import '../../core/refusal.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../data/models.dart';
import '../../data/repositories.dart' show ServerFailure;
import '../../l10n/app_localizations.dart';
import '../agenda/appointment_editor.dart';
import '../brief/weekly_pdf.dart' show showPdfViewer;
import '../reception/reception_ui.dart';

/// Speeches: the PDF of what the head of an office will say, attached to an
/// event of their calendar.

String fileSize(AppLocalizations l, int bytes) => bytes < 1024 * 1024
    ? l.kilobytes((bytes / 1024).ceil())
    : l.megabytes(
        (bytes / 1024 / 1024).toStringAsFixed(
          bytes % (1024 * 1024) == 0 ? 0 : 1,
        ),
      );

/// Opens the PDF inside the app: to read, print or keep.
Future<void> openSpeech(BuildContext context, Speech s) => showPdfViewer(
  context,
  title: (_) => s.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), ''),
  shortTitle: (l) => l.speechVersion(s.number),
  fileName: (_, _) => s.name,
  make: (ref) => ref.read(fileRepositoryProvider).read(s.file),
);

/// « Prêt », « Discours attendu ».
class SpeechPill extends StatelessWidget {
  const SpeechPill({super.key, required this.speech});
  final Speech? speech;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return speech == null
        ? Pill(
            label: l.speechWanted,
            icon: AppIcons.fileDashed,
            color: Palette.accent,
          )
        : Pill(
            label: '${l.speechReady} · v${speech!.number}',
            icon: AppIcons.filePdf,
            color: Palette.ok,
          );
  }
}

/// The speech of an event, inside its details: the current version to read,
/// the earlier ones, and « Déposer » for those who may.
///
/// Nothing at all for the people who have no part in it.
class SpeechBox extends ConsumerWidget {
  const SpeechBox({super.key, required this.event, this.top = 0});
  final SharedEvent event;
  final double top;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final office = Office.fromHost(event.hostId);
    if (!ref.watch(readsSpeechesProvider(office))) {
      return const SizedBox.shrink();
    }
    final versions = ref.watch(
      eventSpeechesProvider((office: office, id: event.id)),
    );
    final sends =
        ref.watch(sendsSpeechesProvider(office)) &&
        (event.kind != EventKind.visit || event.speechWanted);
    if (versions.isEmpty && !event.speechWanted) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final current = versions.firstOrNull;
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailBox(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: Space.s,
                    runSpacing: Space.xs,
                    children: [
                      SpeechPill(speech: current),
                      if (current?.urgent ?? false) const UrgentPill(),
                    ],
                  ),
                  if (versions.isNotEmpty)
                    const Padding(padding: EdgeInsets.only(top: 14)),
                  for (final (i, s) in versions.indexed)
                    Hairline(
                      shown: i > 0,
                      child: _VersionRow(speech: s, current: i == 0),
                    ),
                  // For the office, not for the writer it speaks of.
                  if (current == null &&
                      ref.watch(mayAddEventsProvider(office))) ...[
                    const Padding(padding: EdgeInsets.only(top: 12)),
                    Text(
                      l.speechWantedHint,
                      style: text.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: Palette.muted,
                      ),
                    ),
                  ],
                  if (current != null) ...[
                    const Padding(padding: EdgeInsets.only(top: 12)),
                    PillButton(
                      label: l.speechRead,
                      height: 48,
                      expand: true,
                      icon: const Icon(AppIcons.bookOpenText, size: 18),
                      onPressed: () => openSpeech(context, current),
                    ),
                  ],
                  if (sends) ...[
                    const Padding(padding: EdgeInsets.only(top: 12)),
                    PillButton(
                      label: current == null
                          ? l.speechSend
                          : l.speechSendVersion,
                      kind: current == null ? PillKind.gold : PillKind.outline,
                      height: 48,
                      expand: true,
                      icon: const Icon(AppIcons.uploadSimple, size: 18),
                      onPressed: () => showSpeechUpload(context, event),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VersionRow extends ConsumerWidget {
  const _VersionRow({required this.speech, this.current = false});
  final Speech speech;
  final bool current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final s = speech;
    final uid = ref.watch(currentUserProvider.select((u) => u.value?.uid));
    // Who sent it, or the office itself.
    final mine =
        s.uploadedBy == uid ||
        (ref.watch(currentUserProvider).value?.role.isDesk ?? false);

    Future<void> remove() async {
      final ok = await showAppAlert<bool>(
        context: context,
        title: l.speechRemove,
        message: l.speechRemoveConfirm(isolate(s.name)),
        actions: [AlertAction(l.speechRemove, true, destructive: true)],
      );
      if (ok != true) return;
      await ref.read(speechServiceProvider).remove(s);
      if (context.mounted) {
        toast(context, l.speechRemoved, icon: AppIcons.trash);
      }
    }

    return Row(
      children: [
        Expanded(
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(Radii.button),
              onTap: () => openSpeech(context, s),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: 2,
                        end: 11,
                      ),
                      child: Icon(
                        AppIcons.filePdf,
                        size: 20,
                        color: current ? Palette.ok : Palette.muted,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TrueLines(
                            size: 15,
                            height: 1.4,
                            child: Text(
                              isolate(s.name),
                              style: text.titleSmall?.copyWith(
                                fontSize: 15,
                                height: 1.4,
                                fontWeight: current
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            facts([
                              l.speechVersion(s.number),
                              l.speechBy(
                                isolate(s.uploadedByName),
                                dayAndTime(context, s.uploadedAt),
                              ),
                            ]),
                            style: text.bodySmall?.copyWith(height: 1.67),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (mine)
          IconButton(
            tooltip: l.speechRemove,
            onPressed: remove,
            icon: Icon(AppIcons.trash, size: 18, color: Palette.muted),
          ),
      ],
    );
  }
}

// ---- Sending ------------------------------------------------------------------

/// The PDF chosen by the person: its name and bytes, null when they changed
/// their mind. Replaced in tests.
final pdfPickerProvider =
    Provider<Future<({String name, Uint8List bytes})?> Function()>(
      (ref) => () async {
        final f = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: const ['pdf'],
        );
        return f == null ? null : (name: f.name, bytes: await f.readAsBytes());
      },
    );

Future<void> showSpeechUpload(BuildContext context, SharedEvent event) =>
    showAppDialog<void>(
      context: context,
      builder: (_) => _Upload(event: event),
    );

class _Upload extends ConsumerStatefulWidget {
  const _Upload({required this.event});
  final SharedEvent event;

  @override
  ConsumerState<_Upload> createState() => _UploadState();
}

class _UploadState extends ConsumerState<_Upload> {
  ({String name, Uint8List bytes})? _file;
  SpeechRefusal? _refusal;
  String? _failure;
  late bool _urgent = widget.event.urgent;
  bool _busy = false;

  Future<void> _pick() async {
    final f = await ref.read(pdfPickerProvider)();
    if (f == null || !mounted) return;
    HapticFeedback.selectionClick();
    final refusal = ref.read(speechServiceProvider).check(f.bytes);
    setState(() {
      _refusal = refusal;
      _failure = null;
      _file = refusal == null ? f : null;
    });
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final f = _file!;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await ref
          .read(speechServiceProvider)
          .send(widget.event, pdf: f.bytes, name: f.name, urgent: _urgent);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = e is ServerFailure ? refusalText(l, e) : l.networkError;
      });
      return;
    }
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    Navigator.of(context).pop();
    toast(context, l.speechSent, icon: AppIcons.checkCircle);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final e = widget.event;
    final max = fileSize(l, ref.read(speechServiceProvider).maxBytes);
    final f = _file;
    final problem = switch (_refusal) {
      SpeechRefusal.notPdf => l.speechNotPdf,
      SpeechRefusal.tooLarge => l.speechTooLarge(max),
      null => _failure,
    };
    return FormDialog(
      title: l.speechSend,
      icon: AppIcons.uploadSimple,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: _busy ? l.speechSending : l.send,
          icon: const Icon(AppIcons.paperPlaneTilt, size: 18),
          busy: _busy,
          onPressed: _busy
              ? null
              : f == null
              ? () => setState(() => _refusal ??= SpeechRefusal.notPdf)
              : _send,
        ),
      ],
      child: FormStack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NameText(
                e.title ?? '',
                maxLines: 2,
                style: text.titleMedium?.copyWith(
                  fontSize: 18,
                  height: headLine(context, 1.2),
                  fontWeight: FontWeight.w600,
                  letterSpacing: isArabic(context) ? 0 : -.36,
                ),
              ),
              Text(
                facts([dayAndTime(context, e.start), e.location]),
                style: text.bodySmall?.copyWith(height: 1.5),
              ),
            ],
          ),
          Semantics(
            button: true,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: _busy ? null : _pick,
                borderRadius: BorderRadius.circular(Radii.inner),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(19.5, 19.5, 19.5, 19.5),
                  decoration: ShapeDecoration(
                    color: Palette.card,
                    shape: DashedBox(
                      color: problem != null
                          ? Palette.urgent
                          : f != null
                          ? Palette.ok
                          : Palette.border,
                      dashed: f == null || problem != null,
                    ),
                  ),
                  child: Row(
                    children: [
                      IconBadge(
                        f == null ? AppIcons.fileArrowUp : AppIcons.filePdf,
                        size: 52,
                        iconSize: 24,
                        color: f == null ? Palette.accent : Palette.ok,
                      ),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NameText(
                              f?.name ?? l.speechPick,
                              maxLines: 2,
                              style: text.titleSmall?.copyWith(
                                fontSize: 15,
                                height: readLine(context),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              f == null
                                  ? l.speechPickHint(max)
                                  : fileSize(l, f.bytes.length),
                              style: text.bodyMedium?.copyWith(
                                color: Palette.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_busy) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.chip),
              child: LinearProgressIndicator(
                minHeight: 4,
                color: Palette.accent,
                backgroundColor: Palette.inner,
                semanticsLabel: l.speechSending,
              ),
            ),
          ],
          if (problem != null)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  problem,
                  style: text.bodySmall?.copyWith(color: Palette.urgent),
                ),
              ),
            ),
          UrgencyChoice(
            urgent: _urgent,
            onChanged: (v) => setState(() => _urgent = v),
          ),
        ],
      ),
    );
  }
}

/// A box with a dashed edge, where a file is dropped off; the edge is whole
/// once the file is there.
class DashedBox extends RoundedRectangleBorder {
  const DashedBox({required this.color, required this.dashed})
    : super(borderRadius: const BorderRadius.all(Radius.circular(Radii.inner)));
  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final brush = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final edge = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          rect.deflate(.75),
          const Radius.circular(Radii.inner - .75),
        ),
      );
    if (!dashed) return canvas.drawPath(edge, brush);
    for (final line in edge.computeMetrics()) {
      final step = line.length / (line.length / 7).round();
      for (var at = 0.0; at < line.length; at += step) {
        canvas.drawPath(line.extractPath(at, at + step * .6), brush);
      }
    }
  }
}

// ---- Events -------------------------------------------------------------------

/// One event of an office's calendar, seen by the people entrusted with it.
/// A time that is only « Occupé » is a quiet line, not a card.
class EventRow extends StatelessWidget {
  const EventRow({
    super.key,
    required this.event,
    this.speech,
    this.speechKnown = true,
    this.onTap,
    this.over = false,
    this.under = false,
  });
  final SharedEvent event;

  /// Another row over or under it: the box's edge is not on that side.
  final bool over;
  final bool under;
  final Speech? speech;

  /// False for the people who may not see speeches: an event would
  /// otherwise look as if its speech were still missing.
  final bool speechKnown;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final e = event;
    final hours = text.titleMedium?.copyWith(
      fontSize: 18,
      height: isPhoneWidth(context) ? readLine(context) : 1.2,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final length = duration(l, Duration(minutes: e.minutes));
    final pills = Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      children: [
        EventKindPill(e.kind),
        if (speechKnown && (speech != null || e.speechWanted))
          SpeechPill(speech: speech),
        if (e.urgent || (speech?.urgent ?? false)) const UrgentPill(),
      ],
    );
    final caret = Icon(
      Directionality.of(context) == TextDirection.rtl
          ? AppIcons.caretLeft
          : AppIcons.caretRight,
      size: 18,
      color: Palette.muted,
    );
    final name = NameText(
      e.title!,
      maxLines: 2,
      style: text.titleMedium?.copyWith(
        height: isPhoneWidth(context) ? 1.304 : 1.35,
      ),
    );
    final place = e.location == null
        ? null
        : NameText(
            e.location!,
            maxLines: 2,
            style: text.bodySmall?.copyWith(
              fontSize: isPhoneWidth(context) ? null : 14,
            ),
          );
    return Pressable(
      onTap: onTap,
      radius: Radii.inner,
      semanticLabel: '${hm(context, e.start)}, ${e.title}',
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          17,
          over ? 14 : 15,
          17,
          (isPhoneWidth(context) ? 16 : 15) - (under ? 1 : 0),
        ),
        child: LayoutBuilder(
          builder: (context, box) => isPhoneWidth(context) || box.maxWidth < 300
              // Phones: the time above, so the words keep the full width.
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(hm(context, e.start), style: hours),
                        const Padding(
                          padding: EdgeInsetsDirectional.only(end: 9),
                        ),
                        Expanded(
                          child: Seat(
                            phone: 1.8,
                            child: Text(length, style: text.bodySmall),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: caret,
                        ),
                      ],
                    ),
                    const Padding(padding: EdgeInsets.only(top: 6)),
                    name,
                    ?place,
                    const SizedBox(height: Space.s),
                    pills,
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      // The hour on the line of the title.
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          SizedBox(
                            width: 64,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(padding: EdgeInsets.only(top: 2)),
                                Seat(
                                  upright: 1.4,
                                  big: 1.5,
                                  child: Text(
                                    hm(context, e.start),
                                    style: hours,
                                  ),
                                ),
                                const SizedBox(height: Space.xs),
                                Seat(
                                  upright: 1,
                                  big: 2,
                                  child: Text(length, style: text.bodySmall),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                name,
                                ?place,
                                const SizedBox(height: Space.s),
                                pills,
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(padding: EdgeInsets.only(left: 14)),
                    caret,
                  ],
                ),
        ),
      ),
    );
  }
}

/// The hours already taken, side by side: one sees when the head of the
/// office is free, and nothing else.
class BusyRow extends StatelessWidget {
  const BusyRow({
    super.key,
    required this.events,
    this.over = false,
    this.under = false,
  });
  final bool over;
  final bool under;
  final List<SharedEvent> events;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(17, over ? 4 : 5, 17, under ? 4 : 5),
      child: Wrap(
        spacing: Space.s,
        runSpacing: Space.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.lockSimple, size: 16, color: Palette.muted),
              const SizedBox(width: Space.s),
              Text(
                l.programmeBusy,
                style: text.bodyMedium?.copyWith(
                  height: 1.2,
                  color: Palette.muted,
                ),
              ),
              const SizedBox(width: Space.xs),
            ],
          ),
          for (final e in events)
            Semantics(
              label: l.programmeBusyAt(hmRange(context, e.start, e.end)),
              excludeSemantics: true,
              child: Pill(label: hmRange(context, e.start, e.end), plain: true),
            ),
        ],
      ),
    );
  }
}

/// « jeudi 24 décembre », above the events of a day.
class EventDay extends ConsumerWidget {
  const EventDay({super.key, required this.day, this.first = false});
  final DateTime day;
  final bool first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(minuteProvider);
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final date = latinDigits(DateFormat.MMMMEEEEd(locale).format(day));
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Space.l,
        first ? 0 : 22,
        Space.l,
        10 + lineDrift(context, const [(17, 1.25)]),
      ),
      child: Text(
        DateUtils.isSameDay(day, now) ? facts([l.today, date]) : date,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          height: headLine(context, 1.25),
          letterSpacing: isArabic(context) ? 0 : -.3,
          color: Palette.muted,
        ),
      ),
    );
  }
}

/// The details of an event for the people entrusted with it.
Future<void> showEventSheet(BuildContext context, SharedEvent event) =>
    showAppDialog<void>(
      context: context,
      builder: (_) => _EventSheet(initial: event),
    );

class _EventSheet extends ConsumerWidget {
  const _EventSheet({required this.initial});
  final SharedEvent initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final office = Office.fromHost(initial.hostId);
    // Kept live: a new version or a new time shows at once.
    final e =
        (ref.watch(upcomingEventsProvider(office)).value ?? const [])
            .where((x) => x.id == initial.id)
            .firstOrNull ??
        initial;
    final edits =
        !e.meeting &&
        e.editable &&
        ref.watch(mayAddEventsProvider(office)) &&
        e.kind != EventKind.visit;
    return FormDialog(
      title: e.title ?? l.programmeBusy,
      icon: eventKindIcon(e.kind),
      maxWidth: 560,
      actions: [
        if (edits)
          PillButton(
            label: l.edit,
            kind: PillKind.outline,
            icon: const Icon(AppIcons.pencilSimple, size: 18),
            onPressed: () => showAppointmentEditor(
              context,
              existing: appointmentOf(e),
              eventsFor: office,
              instead: true,
            ),
          ),
        PillButton(
          label: l.close,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: Space.s,
            runSpacing: Space.xs,
            children: [EventKindPill(e.kind), if (e.urgent) const UrgentPill()],
          ),
          const SizedBox(height: Space.m),
          DetailBox(
            rows: [
              DetailFact(
                label: l.meetingWhen,
                value: facts([
                  longDay(context, e.start),
                  hmRange(context, e.start, e.end),
                ]),
              ),
              if (e.location != null)
                DetailFact(label: l.locationLabel, value: isolate(e.location!)),
              if (e.notes != null)
                DetailFact(label: l.eventNotes, value: isolate(e.notes!)),
            ],
          ),
          SpeechBox(event: e, top: Space.m),
        ],
      ),
    );
  }
}

/// The calendar entry behind an event this person added.
Appointment appointmentOf(SharedEvent e) => Appointment(
  id: e.id,
  hostId: e.hostId,
  visitorName: e.title ?? '',
  categoryId: '',
  location: e.location,
  start: e.start,
  minutes: e.minutes,
  kind: e.kind ?? EventKind.mission,
  urgent: e.urgent,
  speechWanted: e.speechWanted,
  notes: e.notes,
  version: e.version,
);

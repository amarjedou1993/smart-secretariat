import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart';
import '../../app/protocol.dart';
import '../../app/reception.dart';
import '../../core/photo.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/select.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';

/// Protocol extras on screen: the Hijri date, holidays and national days,
/// the Friday prayer, a VIP's photo and delegation. Every widget here shows
/// nothing when the module is switched off.

IconData protocolIcon(ProtocolKind k) => switch (k) {
  ProtocolKind.holiday => PhosphorIconsLight.starAndCrescent,
  ProtocolKind.nationalDay => PhosphorIconsLight.flagBanner,
  ProtocolKind.observance => PhosphorIconsLight.sparkle,
};

Color protocolColor(ProtocolKind k) => switch (k) {
  ProtocolKind.holiday => Palette.gold,
  ProtocolKind.nationalDay => Palette.text,
  ProtocolKind.observance => Palette.muted,
};

String protocolKindName(AppLocalizations l, ProtocolKind k) => switch (k) {
  ProtocolKind.holiday => l.protocolKindHoliday,
  ProtocolKind.nationalDay => l.protocolKindNational,
  ProtocolKind.observance => l.protocolKindObservance,
};

/// "Fête nationale · Sénégal", "Aïd el-Fitr", "Journée mondiale du livre".
String protocolTitle(AppLocalizations l, ProtocolDay d, bool ar) =>
    d.kind == ProtocolKind.nationalDay
    ? l.protocolNationalDay(d.name(ar))
    : d.name(ar);

/// The Hijri date of today, or null when the module is off: shown under
/// the Gregorian date in headers.
String? hijriTodayText(BuildContext context, WidgetRef ref) {
  final h = ref.watch(hijriTodayProvider);
  if (h == null) return null;
  return hijriLabel(h, ar: isArabic(context));
}

/// Hijri date and the protocol dates of [day], on one quiet line.
class ProtocolDayStrip extends ConsumerWidget {
  const ProtocolDayStrip({super.key, required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.watch(hijriOfDayProvider(day));
    if (h == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final ar = isArabic(context);
    final events = ref.watch(protocolOfDayProvider(day));
    final prayer = ref.watch(prayerOfDayProvider(day));
    final text = Theme.of(context).textTheme;
    return Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              PhosphorIconsLight.moonStars,
              size: 16,
              color: Palette.gold,
            ),
            const SizedBox(width: Space.s),
            Flexible(
              child: Text(
                hijriLabel(h, ar: ar),
                style: text.bodySmall?.copyWith(color: Palette.gold),
              ),
            ),
          ],
        ),
        for (final e in events)
          Pill(
            label: protocolTitle(l, e.day, ar),
            icon: protocolIcon(e.day.kind),
            color: protocolColor(e.day.kind),
          ),
        if (prayer != null)
          Pill(
            label:
                '${l.fridayPrayer} · ${hmRange(context, prayer.start, prayer.end)}',
            icon: PhosphorIconsLight.mosque,
            color: Palette.muted,
          ),
      ],
    );
  }
}

/// The error a time picker shows when [start] for [minutes] falls on the
/// Friday prayer; null when free or when the module is off.
String? prayerClashText(
  WidgetRef ref,
  BuildContext context,
  DateTime start,
  int minutes,
) {
  if (!ref.read(protocolOnProvider)) return null;
  final s = ref.read(settingsProvider);
  if (!clashesWithPrayer(start, minutes, s)) return null;
  final p = fridayPrayer(start, s)!;
  return AppLocalizations.of(context)
      .errPrayerClash(hm(context, p.start), hm(context, p.end));
}

/// Under a date and time field: the prayer clash (red, blocks saving) or
/// the public holiday that day (gold, a warning only).
class ProtocolTimeNote extends ConsumerWidget {
  const ProtocolTimeNote({
    super.key,
    required this.start,
    required this.minutes,
  });

  final DateTime start;
  final int minutes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(protocolOnProvider)) return const SizedBox.shrink();
    ref.watch(settingsProvider);
    final l = AppLocalizations.of(context);
    final clash = prayerClashText(ref, context, start, minutes);
    final holiday = ref
        .watch(protocolOfDayProvider(DateUtils.dateOnly(start)))
        .where((e) => e.day.kind == ProtocolKind.holiday)
        .firstOrNull;
    if (clash == null && holiday == null) return const SizedBox.shrink();
    final (icon, color, message) = clash != null
        ? (PhosphorIconsLight.mosque, Palette.alert, clash)
        : (
            PhosphorIconsLight.starAndCrescent,
            Palette.gold,
            l.holidayWarning(holiday!.day.name(isArabic(context))),
          );
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: Space.s),
            Expanded(
              child: Text(
                message,
                style: TextStyle(fontSize: 13, color: color, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The calendar's upcoming dates: today, tomorrow, in N days.
String protocolWhen(AppLocalizations l, DateTime date, DateTime today) {
  final days = DateUtils.dateOnly(date)
      .difference(DateUtils.dateOnly(today))
      .inDays;
  return switch (days) {
    0 => l.today,
    1 => l.protocolTomorrow,
    _ => l.protocolInDays(days),
  };
}

// ---------------------------------------------------------------------------
// VIP photo and delegation, at the reception desk.

/// Takes the visitor's portrait: the tablet's camera, or a file on the web.
/// Null if cancelled; [FormatException] if unreadable.
Future<String?> captureVisitorPhoto() async {
  final file = await ImagePicker().pickImage(
    source: kIsWeb ? ImageSource.gallery : ImageSource.camera,
    preferredCameraDevice: CameraDevice.rear,
    maxWidth: 1200,
    maxHeight: 1200,
  );
  if (file == null) return null;
  final uri = portraitDataUri(await file.readAsBytes());
  if (uri == null) throw const FormatException('unreadable image');
  return uri;
}

/// Photo and delegation fields of the register form, for a VIP or a
/// diplomat. Edits [delegation] in place through [onChanged].
class VipFields extends StatefulWidget {
  const VipFields({
    super.key,
    required this.photo,
    required this.onPhoto,
    required this.delegation,
    required this.onChanged,
  });

  final String? photo;
  final ValueChanged<String?> onPhoto;
  final List<DelegationMember> delegation;
  final ValueChanged<List<DelegationMember>> onChanged;

  @override
  State<VipFields> createState() => _VipFieldsState();
}

/// Text buttons aligned with the title above them, still 48 px tall.
final _flush = TextButton.styleFrom(
  padding: EdgeInsets.zero,
  minimumSize: const Size(48, 48),
);

class _VipFieldsState extends State<VipFields> {
  late final _rows = [
    for (final d in widget.delegation)
      (
        TextEditingController(text: d.name),
        TextEditingController(text: d.title),
      ),
  ];
  bool _photoError = false;

  @override
  void dispose() {
    for (final (a, b) in _rows) {
      a.dispose();
      b.dispose();
    }
    super.dispose();
  }

  void _emit() => widget.onChanged([
    for (final (n, t) in _rows)
      if (n.text.trim().isNotEmpty)
        DelegationMember(
          name: n.text.trim(),
          title: t.text.trim().isEmpty ? null : t.text.trim(),
        ),
  ]);

  Future<void> _take() async {
    try {
      final p = await captureVisitorPhoto();
      if (p == null) return;
      HapticFeedback.selectionClick();
      setState(() => _photoError = false);
      widget.onPhoto(p);
    } on FormatException {
      setState(() => _photoError = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final image = photoProvider(widget.photo);
    return Container(
      padding: const EdgeInsets.all(Space.m),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.field),
        color: Palette.gold.withValues(alpha: .06),
        border: Border.all(color: Palette.gold.withValues(alpha: .3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: image == null ? l.visitorPhotoTake : l.visitorPhoto,
                child: InkWell(
                  onTap: _take,
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Palette.surfaceHigh,
                      border: Border.all(color: Palette.gold, width: 1.4),
                      image: image == null
                          ? null
                          : DecorationImage(image: image, fit: BoxFit.cover),
                    ),
                    child: image == null
                        ? const Icon(
                            PhosphorIconsLight.cameraPlus,
                            color: Palette.gold,
                            size: 28,
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.visitorPhoto, style: text.titleMedium),
                    const SizedBox(height: Space.xs),
                    Wrap(
                      spacing: Space.m,
                      children: [
                        TextButton(
                          style: _flush,
                          onPressed: _take,
                          child: Text(
                            image == null
                                ? l.visitorPhotoTake
                                : l.visitorPhotoRetake,
                          ),
                        ),
                        if (image != null)
                          TextButton(
                            style: _flush,
                            onPressed: () => widget.onPhoto(null),
                            child: Text(
                              l.removePhoto,
                              style: const TextStyle(color: Palette.muted),
                            ),
                          ),
                      ],
                    ),
                    if (_photoError)
                      Text(
                        l.photoError,
                        style: const TextStyle(
                          color: Palette.alert,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          Text(l.delegation, style: text.labelMedium),
          Text(l.delegationHint, style: text.bodySmall),
          const SizedBox(height: Space.s),
          for (var i = 0; i < _rows.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _rows[i].$1,
                      onChanged: (_) => _emit(),
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l.delegateName,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _rows[i].$2,
                      onChanged: (_) => _emit(),
                      decoration: InputDecoration(
                        labelText: l.delegateTitle,
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l.delegateRemove(
                      _rows[i].$1.text.trim().isEmpty
                          ? '${i + 1}'
                          : _rows[i].$1.text.trim(),
                    ),
                    onPressed: () {
                      final (a, b) = _rows.removeAt(i);
                      a.dispose();
                      b.dispose();
                      setState(() {});
                      _emit();
                    },
                    icon: const Icon(
                      PhosphorIconsLight.x,
                      size: 18,
                      color: Palette.muted,
                    ),
                  ),
                ],
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ActionChip(
              avatar: const Icon(
                PhosphorIconsLight.userPlus,
                size: 16,
                color: Palette.gold,
              ),
              label: Text(l.delegationAdd),
              onPressed: () => setState(
                () => _rows.add((
                  TextEditingController(),
                  TextEditingController(),
                )),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The delegation under a visitor: who, and their function.
class DelegationList extends StatelessWidget {
  const DelegationList({super.key, required this.members, this.center = false});
  final List<DelegationMember> members;
  final bool center;

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              PhosphorIconsLight.usersThree,
              size: 18,
              color: Palette.gold,
            ),
            const SizedBox(width: Space.s),
            Flexible(
              child: Text(
                l.delegationCount(members.length),
                style: text.labelLarge?.copyWith(color: Palette.gold),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.s),
        for (final m in members)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.xs),
            child: Text(
              [
                isolate(m.name),
                if (m.title != null) isolate(m.title!),
              ].map(isolate).join(' · '),
              textAlign: center ? TextAlign.center : TextAlign.start,
              style: text.bodyMedium,
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Calendar page (super-admin).

class ProtocolCalendarScreen extends ConsumerStatefulWidget {
  const ProtocolCalendarScreen({super.key, this.readOnly = false});

  /// The cabinet's view (/protocol): the same calendar, without editing,
  /// which stays with the super-admin (/admin/protocol).
  final bool readOnly;

  @override
  ConsumerState<ProtocolCalendarScreen> createState() =>
      _ProtocolCalendarScreenState();
}

class _ProtocolCalendarScreenState
    extends ConsumerState<ProtocolCalendarScreen> {
  final _search = TextEditingController();
  ProtocolKind? _kind;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _save(List<ProtocolDay> days, String message) async {
    final s = ref.read(settingsProvider);
    await ref
        .read(settingsServiceProvider)
        .save(s.copyWith(protocolDays: days));
    if (mounted) toast(context, message, icon: PhosphorIconsLight.checkCircle);
  }

  Future<void> _restore() async {
    final s = ref.read(settingsProvider);
    final map = {...s.toMap(), 'protocolDays': null};
    await ref.read(settingsServiceProvider).save(AppSettings.fromMap(map));
    if (!mounted) return;
    toast(
      context,
      AppLocalizations.of(context).protocolRestored,
      icon: PhosphorIconsLight.arrowCounterClockwise,
    );
  }

  Future<void> _edit(List<ProtocolDay> all, [ProtocolDay? d]) async {
    final l = AppLocalizations.of(context);
    final result = await showAppDialog<_EditResult>(
      context: context,
      builder: (_) => _ProtocolDayEditor(existing: d),
    );
    if (result == null) return;
    if (result.delete) {
      await _save([
        for (final x in all)
          if (x.id != d!.id) x,
      ], l.protocolDeleted);
      return;
    }
    final saved = result.day!;
    await _save(
      d == null
          ? [...all, saved]
          : [for (final x in all) x.id == d.id ? saved : x],
      l.protocolSaved,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = isArabic(context);
    final s = ref.watch(settingsProvider);
    final all = protocolCalendar(s);
    final today = DateUtils.dateOnly(ref.watch(minuteProvider));
    final q = _search.text.trim().toLowerCase();

    // Next occurrence of each date, so the list reads like an agenda.
    DateTime next(ProtocolDay d) {
      if (d.hijri) {
        final h = hijriOf(today, adjust: s.hijriAdjust);
        for (final y in [h.year, h.year + 1]) {
          final g = gregorianOf(y, d.month, d.day, adjust: s.hijriAdjust);
          if (!g.isBefore(today)) return g;
        }
        return today;
      }
      final g = DateTime(today.year, d.month, d.day);
      return g.isBefore(today) ? DateTime(today.year + 1, d.month, d.day) : g;
    }

    final shown = [
      for (final d in all)
        if ((_kind == null || d.kind == _kind) &&
            (q.isEmpty ||
                d.nameFr.toLowerCase().contains(q) ||
                d.nameAr.contains(q)))
          (day: d, date: next(d)),
    ]..sort((a, b) => a.date.compareTo(b.date));

    final locale = ar ? 'ar' : 'fr';
    String month(DateTime d) => latinDigits(DateFormat.yMMMM(locale).format(d));

    final rows = <Widget>[];
    String? lastMonth;
    for (var i = 0; i < shown.length; i++) {
      final e = shown[i];
      final m = month(e.date);
      if (m != lastMonth) {
        lastMonth = m;
        rows.add(
          Padding(
            padding: const EdgeInsets.only(top: Space.l, bottom: Space.s),
            child: Text(
              m[0].toUpperCase() + m.substring(1),
              style: text.labelSmall?.copyWith(color: Palette.gold),
            ),
          ),
        );
      }
      rows.add(
        Reveal(
          index: i.clamp(0, 12),
          child: _ProtocolRow(
            day: e.day,
            date: e.date,
            today: today,
            onTap: widget.readOnly ? null : () => _edit(all, e.day),
          ),
        ),
      );
    }

    return AppShell(
      location: widget.readOnly ? '/protocol' : '/admin/protocol',
      title: l.protocolCalendar,
      subtitle: l.protocolCalendarSubtitle,
      actions: [
        if (!widget.readOnly)
          PillButton(
            label: l.protocolAdd,
            icon: const Icon(PhosphorIconsLight.plus, size: 20),
            onPressed: () => _edit(all),
          ),
      ],
      child: ListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: l.protocolSearch,
                      prefixIcon: const Icon(
                        PhosphorIconsLight.magnifyingGlass,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.m),
                  FadingRow(
                    children: [
                      for (final k in [null, ...ProtocolKind.values])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            end: Space.s,
                          ),
                          child: ChoiceChip(
                            avatar: k == null
                                ? null
                                : Icon(
                                    protocolIcon(k),
                                    size: 16,
                                    color: protocolColor(k),
                                  ),
                            label: Text(
                              k == null
                                  ? '${l.allCategories} · ${all.length}'
                                  : '${protocolKindName(l, k)} · ${all.where((d) => d.kind == k).length}',
                            ),
                            selected: _kind == k,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _kind = k),
                          ),
                        ),
                    ],
                  ),
                  if (shown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: Space.xl),
                      child: EmptyState(
                        icon: PhosphorIconsLight.calendarStar,
                        message: l.protocolEmpty,
                        art: EmptyArt.night,
                      ),
                    )
                  else
                    ...rows,
                  if (s.protocolDays != null && !widget.readOnly) ...[
                    const SizedBox(height: Space.xl),
                    Center(
                      child: PillButton(
                        label: l.protocolRestore,
                        kind: PillKind.ghost,
                        icon: const Icon(
                          PhosphorIconsLight.arrowCounterClockwise,
                          size: 18,
                        ),
                        onPressed: _restore,
                      ),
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

class _ProtocolRow extends ConsumerWidget {
  const _ProtocolRow({
    required this.day,
    required this.date,
    required this.today,
    required this.onTap,
  });

  final ProtocolDay day;
  final DateTime date;
  final DateTime today;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = isArabic(context);
    final color = protocolColor(day.kind);
    final soon = date.difference(today).inDays <= 7;
    final adjust = ref.watch(settingsProvider.select((s) => s.hijriAdjust));
    final when = day.hijri
        ? '${_dayDate(context, date)} · ${hijriLabel(hijriOf(date, adjust: adjust), ar: ar, year: false)}'
        : _dayDate(context, date);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Radii.field),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.m,
              vertical: Space.sm,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.field),
              color: Palette.surface,
              border: Border.all(
                color: soon ? Palette.gold.withValues(alpha: .5) : Palette.line,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: .12),
                  ),
                  child: Icon(protocolIcon(day.kind), color: color, size: 20),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NameText(
                        protocolTitle(l, day, ar),
                        maxLines: 2,
                        style: text.titleMedium,
                      ),
                      Text(when, style: text.bodySmall),
                    ],
                  ),
                ),
                if (soon) ...[
                  const SizedBox(width: Space.s),
                  Pill(label: protocolWhen(l, date, today)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditResult {
  const _EditResult.save(ProtocolDay this.day) : delete = false;
  const _EditResult.delete() : day = null, delete = true;
  final ProtocolDay? day;
  final bool delete;
}

class _ProtocolDayEditor extends StatefulWidget {
  const _ProtocolDayEditor({this.existing});
  final ProtocolDay? existing;

  @override
  State<_ProtocolDayEditor> createState() => _ProtocolDayEditorState();
}

class _ProtocolDayEditorState extends State<_ProtocolDayEditor> {
  late final _fr = TextEditingController(text: widget.existing?.nameFr);
  late final _ar = TextEditingController(text: widget.existing?.nameAr);
  late ProtocolKind _kind = widget.existing?.kind ?? ProtocolKind.nationalDay;
  late bool _hijri = widget.existing?.hijri ?? false;
  late int _month = widget.existing?.month ?? 1;
  late int _day = widget.existing?.day ?? 1;
  bool _tried = false;

  @override
  void dispose() {
    _fr.dispose();
    _ar.dispose();
    super.dispose();
  }

  void _save() {
    setState(() => _tried = true);
    if (_fr.text.trim().isEmpty || _ar.text.trim().isEmpty) return;
    HapticFeedback.mediumImpact();
    final maxDay = _hijri ? 30 : DateUtils.getDaysInMonth(2028, _month);
    Navigator.of(context).pop(
      _EditResult.save(
        ProtocolDay(
          id:
              widget.existing?.id ??
              'custom-${DateTime.now().microsecondsSinceEpoch}',
          kind: _kind,
          nameFr: _fr.text.trim(),
          nameAr: _ar.text.trim(),
          month: _month,
          day: _day.clamp(1, maxDay),
          hijri: _hijri,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ar = isArabic(context);
    final national = _kind == ProtocolKind.nationalDay;
    final months = _hijri
        ? (ar ? hijriMonthsAr : hijriMonthsFr)
        : [
            for (var m = 1; m <= 12; m++)
              DateFormat.MMMM(ar ? 'ar' : 'fr').format(DateTime(2028, m)),
          ];
    final maxDay = _hijri ? 30 : DateUtils.getDaysInMonth(2028, _month);
    return FormDialog(
      title: widget.existing == null ? l.protocolAdd : l.protocolEdit,
      icon: PhosphorIconsLight.calendarStar,
      maxWidth: 560,
      actions: [
        if (widget.existing != null)
          PillButton(
            label: l.protocolDelete,
            kind: PillKind.ghost,
            onPressed: () =>
                Navigator.of(context).pop(const _EditResult.delete()),
          )
        else
          PillButton(
            label: l.cancel,
            kind: PillKind.ghost,
            onPressed: () => Navigator.of(context).pop(),
          ),
        PillButton(
          label: l.save,
          icon: const Icon(PhosphorIconsLight.checkCircle, size: 18),
          onPressed: _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              for (final k in ProtocolKind.values)
                ChoiceChip(
                  avatar: Icon(
                    protocolIcon(k),
                    size: 16,
                    color: protocolColor(k),
                  ),
                  label: Text(protocolKindName(l, k)),
                  selected: _kind == k,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _kind = k),
                ),
            ],
          ),
          const SizedBox(height: Space.l),
          TextField(
            controller: _fr,
            autofocus: widget.existing == null,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: national ? l.protocolCountryFr : l.protocolNameFr,
              errorText: _tried && _fr.text.trim().isEmpty
                  ? l.errProtocolNameFr
                  : null,
            ),
          ),
          const SizedBox(height: Space.m),
          TextField(
            controller: _ar,
            onChanged: (_) => setState(() {}),
            textDirection: TextDirection.rtl,
            decoration: InputDecoration(
              labelText: national ? l.protocolCountryAr : l.protocolNameAr,
              errorText: _tried && _ar.text.trim().isEmpty
                  ? l.errProtocolNameAr
                  : null,
            ),
          ),
          const SizedBox(height: Space.l),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              for (final h in [false, true])
                ChoiceChip(
                  label: Text(h ? l.protocolHijri : l.protocolGregorian),
                  selected: _hijri == h,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _hijri = h),
                ),
            ],
          ),
          const SizedBox(height: Space.m),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: AppSelect<int>(
                  key: ValueKey('month-$_hijri'),
                  label: l.protocolMonth,
                  initialValue: _month,
                  options: [
                    for (var m = 1; m <= 12; m++)
                      SelectOption(value: m, label: months[m - 1]),
                  ],
                  onChanged: (m) => setState(() => _month = m),
                ),
              ),
              const SizedBox(width: Space.s),
              Expanded(
                flex: 2,
                child: AppSelect<int>(
                  key: ValueKey('day-$_hijri-$_month'),
                  label: l.protocolDay,
                  initialValue: _day.clamp(1, maxDay),
                  options: [
                    for (var d = 1; d <= maxDay; d++)
                      SelectOption(value: d, label: '$d'),
                  ],
                  onChanged: (d) => setState(() => _day = d),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _dayDate(BuildContext context, DateTime d) {
  final s = latinDigits(
    DateFormat.MMMMEEEEd(isArabic(context) ? 'ar' : 'fr').format(d),
  );
  return s[0].toUpperCase() + s.substring(1);
}

/// For a picked time: true (and a short message) when it falls on the
/// Friday prayer, so the caller keeps the previous time.
bool refusePrayerTime(
  WidgetRef ref,
  BuildContext context,
  DateTime t, [
  int minutes = 30,
]) {
  final clash = prayerClashText(ref, context, t, minutes);
  if (clash == null) return false;
  toast(context, clash, icon: PhosphorIconsLight.mosque);
  return true;
}

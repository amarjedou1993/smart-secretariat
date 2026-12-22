import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart' show moduleOnProvider;
import '../../app/calls.dart';
import '../../app/providers.dart';
import '../../app/staff.dart' show staffPeopleProvider;
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/ornaments.dart' show Reveal;
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import 'call_ui.dart';
import 'keypad.dart';

/// « Appels »: the cabinet's lines in one tap, and the calls of the week.
class CallsScreen extends ConsumerStatefulWidget {
  const CallsScreen({super.key});

  @override
  ConsumerState<CallsScreen> createState() => _CallsScreenState();
}

class _CallsScreenState extends ConsumerState<CallsScreen> {
  bool _keypad = false;

  @override
  void initState() {
    super.initState();
    // Opening the page reads the missed calls.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(callsSeenAtProvider.notifier)
            .markSeen(ref.read(clockProvider)());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final user = ref.watch(currentUserProvider).value;
    final people = ref.watch(staffPeopleProvider).value ?? const <Person>[];
    final sg = ref.watch(moduleOnProvider(AppModule.sgOffice));
    final mine = user == null ? const <String>{} : linesOf(user);
    Person? head(Role r) =>
        people.where((p) => p.role == r && p.active).firstOrNull;
    final minister = head(Role.minister);
    final secGen = sg ? head(Role.secretaryGeneral) : null;
    final quick = <(String, String, String)>[
      if (minister != null) (minister.id, minister.fullName, minister.titleFr),
      if (secGen != null) (secGen.id, secGen.fullName, secGen.titleFr),
      (deskLine(Office.minister), l.callDeskMinister, ''),
      if (sg) (deskLine(Office.sg), l.callDeskSg, ''),
    ].where((q) => !mine.contains(q.$1) && q.$1 != user?.personId).toList();
    final calls = ref.watch(myCallsProvider).value ?? const <VoiceCall>[];
    final canCall = user != null && canPlaceCalls(user.role);

    final phone = MediaQuery.sizeOf(context).width < 600;
    return AppShell(
      location: '/calls',
      title: l.navCalls,
      subtitle: l.callsSubtitle,
      child: PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          if (canCall) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Segmented<bool>(
                  value: _keypad,
                  onChanged: (v) => setState(() => _keypad = v),
                  segments: [
                    Segment(false, l.navCalls, icon: AppIcons.phone),
                    Segment(true, l.callKeypad, icon: AppIcons.keypad),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Space.l),
          ],
          if (_keypad && canCall)
            const CallKeypad()
          else ...[
            if (canCall) ...[
              BoxSection(
                rows: true,
                heading: SectionHeading(
                  label: l.callsQuick,
                  tone: BoxTone.people,
                  icon: AppIconsFill.phone,
                ),
                note: l.callsHint,
                // Phones: one line per person, as in Apple's Phone. Wider: a
                // grid that fills the width, up to four across.
                child: phone
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (i, (line, name, _)) in quick.indexed)
                            GroupedItem(
                              index: i,
                              child: _QuickRow(
                                line: line,
                                name: lineName(l, line, name),
                              ),
                            ),
                        ],
                      )
                    : LayoutBuilder(
                        builder: (context, box) {
                          final cols = (box.maxWidth / 220).floor().clamp(2, 4);
                          final w =
                              (box.maxWidth - Space.m * (cols - 1)) / cols;
                          return Wrap(
                            spacing: Space.m,
                            runSpacing: Space.m,
                            children: [
                              for (final (i, (line, name, _)) in quick.indexed)
                                SizedBox(
                                  width: w,
                                  child: Reveal(
                                    index: i,
                                    child: _QuickLine(
                                      line: line,
                                      name: lineName(l, line, name),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
              ),
              SizedBox(height: lookBoxed ? Space.l : Space.xl2),
            ],
            BoxSection(
              rows: true,
              heading: SectionHeading(
                label: l.callsRecent,
                count: calls.length,
                tone: BoxTone.progress,
                icon: AppIconsFill.clock,
              ),
              child: calls.isEmpty
                  ? EmptyState(
                      icon: AppIcons.phone,
                      message: l.callsEmpty,
                      art: EmptyArt.night,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, c) in calls.indexed)
                          GroupedItem(
                            index: i,
                            gap: Space.s,
                            gapAbove: true,
                            child: _CallRow(call: c, mine: mine),
                          ),
                      ],
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickLine extends ConsumerWidget {
  const _QuickLine({required this.line, required this.name});
  final String line;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      child: Pressable(
        radius: cardRadius(context),
        semanticLabel: '${l.callAction} · $name',
        onTap: () => ref
            .read(callControllerProvider.notifier)
            .call(line: line, name: name),
        child: Container(
          padding: const EdgeInsets.all(Space.card),
          decoration: cardDecoration(context),
          child: Column(
            children: [
              LineAvatar(line: line, name: name, size: 64),
              const SizedBox(height: Space.sm),
              SizedBox(
                height: 40,
                child: Center(
                  child: NameText(
                    name,
                    maxLines: 2,
                    center: true,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: Palette.text,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Space.sm),
              Container(
                height: 40,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: Space.m),
                // Green like a phone's call key, soft so it stays calm.
                decoration: BoxDecoration(
                  color: Palette.okSoft,
                  borderRadius: BorderRadius.circular(Radii.button),
                ),
                // Full width, and the word shrinks rather than « Appel… ».
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIconsFill.phone, size: 16, color: Palette.ok),
                      const SizedBox(width: Space.s),
                      Text(
                        l.callAction,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Palette.ok,
                        ),
                      ),
                    ],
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

/// A person one tap away, on a phone: portrait, name, green call button.
class _QuickRow extends ConsumerWidget {
  const _QuickRow({required this.line, required this.name});
  final String line;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Pressable(
      radius: Radii.inner,
      semanticLabel: '${l.callAction} · $name',
      onTap: () => ref
          .read(callControllerProvider.notifier)
          .call(line: line, name: name),
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m,
            vertical: Space.sm,
          ),
          child: Row(
            children: [
              LineAvatar(line: line, name: name, size: 48),
              const SizedBox(width: Space.sm),
              Expanded(
                child: NameText(
                  name,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: Palette.text,
                  ),
                ),
              ),
              const SizedBox(width: Space.sm),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Palette.okSoft,
                ),
                child: Icon(AppIconsFill.phone, size: 20, color: Palette.ok),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CallRow extends ConsumerWidget {
  const _CallRow({required this.call, required this.mine});
  final VoiceCall call;
  final Set<String> mine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final c = call;
    final incoming = mine.contains(c.toLine);
    final line = incoming ? c.fromLine : c.toLine;
    final name = lineName(l, line, incoming ? c.fromName : c.toName);
    final missed = incoming && c.status == CallStatus.missed;
    final (icon, color, kind) = missed
        ? (AppIcons.phoneX, Palette.alert, l.callMissedShort)
        : incoming
        ? (AppIcons.phoneIncoming, Palette.muted, l.callIncomingShort)
        : (AppIcons.phoneOutgoing, Palette.muted, l.callOutgoing);
    final talked = c.talked;
    final busy = ref.watch(callControllerProvider.select((s) => s != null));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: 12),
      decoration: lookBoxed
          ? cardDecoration(context, shadow: false)
          : BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Palette.line),
              color: Palette.surface,
            ),
      child: Row(
        children: [
          LineAvatar(line: line, name: name, size: 40),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NameText(
                  name,
                  style: text.bodyLarge?.copyWith(
                    color: missed ? Palette.alert : null,
                  ),
                ),
                const SizedBox(height: Space.xs),
                Row(
                  children: [
                    Icon(icon, size: 16, color: color),
                    const SizedBox(width: Space.xs),
                    Flexible(
                      child: Text(
                        [
                          kind,
                          '${dayHeading(context, l, c.createdAt, ref.read(clockProvider)())} ${hm(context, c.createdAt)}',
                          if (talked != null) clockOf(talked),
                        ].map(isolate).join(' · '),
                        maxLines: 2,
                        style: text.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.s),
          IconButton(
            tooltip: l.callBack,
            onPressed: busy
                ? null
                : () => ref
                      .read(callControllerProvider.notifier)
                      .call(line: line, name: name),
            icon: Icon(AppIconsFill.phone, color: Palette.ok),
          ),
        ],
      ),
    );
  }
}

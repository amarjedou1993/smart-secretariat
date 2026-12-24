import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/cleared.dart';
import '../../app/admin.dart' show moduleOnProvider;
import '../../app/calls.dart';
import '../../app/providers.dart';
import '../../app/staff.dart' show staffPeopleProvider;
import '../../core/widgets/swipe.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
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
    final calls = ref
        .watch(clearedProvider)
        .keep(
          ref.watch(myCallsProvider).value ?? const <VoiceCall>[],
          Clearable.call,
        );
    final canCall = user != null && canPlaceCalls(user.role);

    final phone = MediaQuery.sizeOf(context).width < 600;
    final choice = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Segmented<bool>(
        value: _keypad,
        onChanged: (v) => setState(() => _keypad = v),
        segments: [
          Segment(false, l.navCalls, icon: AppIcons.phone),
          Segment(true, l.callKeypad, icon: AppIcons.keypad),
        ],
      ),
    );
    return AppShell(
      location: '/calls',
      title: l.navCalls,
      subtitle: l.callsSubtitle,
      child: PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          if (canCall) ...[
            if (!_keypad) ...[
              Align(alignment: AlignmentDirectional.centerStart, child: choice),
              Padding(padding: EdgeInsets.only(top: phone ? 24 : Space.l)),
            ],
          ],
          if (_keypad && canCall)
            CallKeypad(head: choice)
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
                // One line per person, as in Apple's Phone; two columns
                // where the page has room.
                child: RowGrid(
                  children: [
                    for (final (line, name, _) in quick)
                      _QuickRow(line: line, name: lineName(l, line, name)),
                  ],
                ),
              ),
              SizedBox(height: sectionGap(context)),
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
                      roomy: true,
                      icon: AppIcons.phone,
                      message: l.callsEmpty,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, c) in calls.indexed)
                          GroupedItem(
                            index: i,
                            gap: Space.s,
                            gapAbove: true,
                            child: SwipeRow(
                              clear: Clearable.call(c),
                              child: _CallRow(call: c, mine: mine),
                            ),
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
          padding: const EdgeInsetsDirectional.fromSTEB(17, 12, 15, 12),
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
              const CallRound(),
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
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: lookBoxed
          ? cardDecoration(context, shadow: false)
          : BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Palette.line),
              color: Palette.surface,
            ),
      child: Row(
        children: [
          LineAvatar(line: line, name: name, size: 44),
          const Padding(padding: EdgeInsetsDirectional.only(end: 14)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NameText(
                  name,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 15,
                    height: readLine(context),
                    fontWeight: FontWeight.w600,
                    color: missed ? Palette.alert : Palette.text,
                  ),
                ),
                Row(
                  children: [
                    Icon(icon, size: 15, color: color),
                    const Padding(padding: EdgeInsetsDirectional.only(end: 6)),
                    Flexible(
                      child: Text(
                        facts([
                          kind,
                          '${dayHeading(context, l, c.createdAt, ref.read(clockProvider)())} ${hm(context, c.createdAt)}',
                          if (talked != null) clockOf(talked),
                        ]),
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
            padding: EdgeInsets.zero,
            icon: Opacity(opacity: busy ? .5 : 1, child: const CallRound()),
          ),
        ],
      ),
    );
  }
}

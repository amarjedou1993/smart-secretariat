import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/staff.dart' show presenceProvider;
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart' show EmptyState;
import '../staff/staff_ui.dart' show PresenceDot;

/// Chooses several people, as Apple's « Add people »: a white box with one
/// line per person, their portrait first and a round tick last.
class PeoplePick extends ConsumerStatefulWidget {
  const PeoplePick({
    super.key,
    required this.people,
    required this.selected,
    required this.onToggle,
  });
  final List<Person> people;
  final Set<String> selected;
  final ValueChanged<Person> onToggle;

  @override
  ConsumerState<PeoplePick> createState() => _PeoplePickState();
}

class _PeoplePickState extends ConsumerState<PeoplePick> {
  final _search = TextEditingController();
  String _query = '';

  /// Those chosen when the window opened come first and stay there: lines
  /// never move under the finger.
  late final _first = {...widget.selected};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ar = Directionality.of(context) == TextDirection.rtl;
    final presence = ref.watch(presenceProvider).value ?? const {};
    bool matches(Person p) =>
        _query.isEmpty ||
        '${p.fullName} ${p.titleFr} ${p.titleAr}'.toLowerCase().contains(
          _query,
        );
    final people = [
      for (final p in widget.people)
        if (_first.contains(p.id) && matches(p)) p,
      for (final p in widget.people)
        if (!_first.contains(p.id) && matches(p)) p,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.people.length > 10) ...[
          SearchField(
            controller: _search,
            width: double.infinity,
            tall: true,
            inForm: true,
            hint: l.filterSearchPeople,
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          ),
          const SizedBox(height: Space.s),
        ],
        if (people.isEmpty)
          EmptyState(
            roomy: true,
            icon: AppIcons.userFocus,
            message: l.noResults,
          )
        else
          Container(
            decoration: cardDecoration(context),
            clipBehavior: Clip.antiAlias,
            padding: EdgeInsets.symmetric(vertical: boxEdge() == null ? 1 : 0),
            child: Material(
              type: MaterialType.transparency,
              child: ShowMore(
                items: people,
                pageSize: 6,
                inset: 13,
                builder: (context, p, i) => Column(
                  children: [
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: Palette.line,
                        indent: 69,
                        endIndent: 17,
                      ),
                    _PickLine(
                      leading: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          GoldAvatar(
                            initials: p.initials,
                            size: 40,
                            photo: photoProvider(p.photoUrl),
                          ),
                          if (presence[p.id] case final state?)
                            PositionedDirectional(
                              end: -1,
                              bottom: -1,
                              child: PresenceDot(state),
                            ),
                        ],
                      ),
                      title: p.fullName,
                      detail: ar ? p.titleAr : p.titleFr,
                      selected: widget.selected.contains(p.id),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onToggle(p);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PickLine extends StatelessWidget {
  const _PickLine({
    required this.leading,
    required this.title,
    this.detail,
    required this.selected,
    required this.onTap,
  });
  final Widget leading;
  final String title;
  final String? detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 9.5),
            child: Row(
              children: [
                leading,
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isolate(title),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium?.copyWith(
                          fontSize: 15,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (detail != null)
                        Text(
                          detail!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(height: 1.3),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.sm),
                RoundTick(on: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chooses bodies under supervision.
class OrgansPick extends StatelessWidget implements FormBlocks {
  @override
  FormBlock get formBlock => FormBlock.chips;

  const OrgansPick({
    super.key,
    required this.organs,
    required this.selected,
    required this.onToggle,
  });
  final List<Organ> organs;
  final Set<String> selected;
  final ValueChanged<Organ> onToggle;

  @override
  Widget build(BuildContext context) {
    final ar = Directionality.of(context) == TextDirection.rtl;
    return ChipLines(
      children: [
        for (final o in organs)
          Choice(
            label: o.name(ar),
            selected: selected.contains(o.id),
            onSelected: (_) {
              HapticFeedback.selectionClick();
              onToggle(o);
            },
          ),
      ],
    );
  }
}

/// Apple's round tick: an empty ring, or a full disc with its check.
class RoundTick extends StatelessWidget {
  const RoundTick({super.key, required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180),
    curve: Motion.out,
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: on ? Palette.ink : null,
      border: Border.all(
        color: on ? Palette.ink : Palette.placeholder,
        width: 1.25,
      ),
    ),
    child: on ? Icon(AppIcons.check, size: 14, color: Palette.onInk) : null,
  );
}

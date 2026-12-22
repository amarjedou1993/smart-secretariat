import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/photo.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

/// Chooses several people, as Apple's « Add people »: a white box with one
/// line per person, their portrait first and a round tick last.
class PeoplePick extends StatefulWidget {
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
  State<PeoplePick> createState() => _PeoplePickState();
}

class _PeoplePickState extends State<PeoplePick> {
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
            hint: l.searchHint,
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          ),
          const SizedBox(height: Space.sm),
        ],
        if (people.isEmpty)
          Padding(
            padding: const EdgeInsets.all(Space.m),
            child: Text(
              l.noResults,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )
        else
          Container(
            decoration: cardDecoration(context),
            clipBehavior: Clip.antiAlias,
            child: Material(
              type: MaterialType.transparency,
              child: ShowMore(
                items: people,
                pageSize: 6,
                builder: (context, p, i) => Column(
                  children: [
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: Palette.line,
                        indent: Space.m + 40 + Space.sm,
                      ),
                    _PersonLine(
                      person: p,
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

class _PersonLine extends StatelessWidget {
  const _PersonLine({
    required this.person,
    required this.selected,
    required this.onTap,
  });
  final Person person;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ar = Directionality.of(context) == TextDirection.rtl;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.m,
              vertical: Space.s,
            ),
            child: Row(
              children: [
                GoldAvatar(
                  initials: person.initials,
                  size: 40,
                  photo: photoProvider(person.photoUrl),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NameText(
                        person.fullName,
                        style: text.titleMedium?.copyWith(
                          fontSize: 15,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        ar ? person.titleAr : person.titleFr,
                        maxLines: 1,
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

/// Apple's round tick: an empty ring, or a full disc with its check.
class RoundTick extends StatelessWidget {
  const RoundTick({super.key, required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180),
    curve: Curves.easeOutCubic,
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: on ? Palette.ink : null,
      border: Border.all(
        color: on ? Palette.ink : Palette.placeholder,
        width: 1.5,
      ),
    ),
    child: on
        ? Icon(PhosphorIconsBold.check, size: 14, color: Palette.onInk)
        : null,
  );
}

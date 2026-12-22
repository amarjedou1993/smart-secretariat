import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import 'providers.dart';
import 'staff.dart' show staffPeopleProvider;

/// A post of the official organigramme that nobody in the directory holds
/// yet. It is never a [Person], so it cannot be summoned, invited or chosen.
typedef OpenPost = ({Post post, Directorate directorate, int seats});

/// The posts still to be confirmed, in the order of the organigramme. A post
/// with several seats is listed once, with the [OpenPost.seats] left.
List<OpenPost> openPosts(
  Iterable<Directorate> directorates,
  Iterable<Person> people,
) {
  final held = <String, int>{};
  for (final p in people) {
    if (p.active && p.postId != null) {
      held.update(p.postId!, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  return [
    for (final d in directorates)
      for (final post in d.posts)
        if (post.seats > (held[post.id] ?? 0))
          (
            post: post,
            directorate: d,
            seats: post.seats - (held[post.id] ?? 0),
          ),
  ];
}

final structureProvider = StreamProvider<List<Directorate>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchDirectorates(),
);

/// Empty until both the structure and the people are known, so a post that
/// someone holds never shows as open while the page loads.
final openPostsProvider = Provider<List<OpenPost>>((ref) {
  final directorates = ref.watch(structureProvider).value;
  final people = ref.watch(staffPeopleProvider).value;
  if (directorates == null || people == null) return const [];
  return openPosts(directorates, people);
});

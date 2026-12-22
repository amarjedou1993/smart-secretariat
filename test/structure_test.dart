import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/app/structure.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/models.dart';

void main() {
  const dirs = DemoData.directorates;
  final posts = [for (final d in dirs) ...d.posts];

  test('the structure is the one of décret 182-2024', () {
    expect(dirs.where((d) => d.nameFr.startsWith('Direction ')).length, 11);
    for (final d in dirs.where((d) => d.nameFr.startsWith('Direction '))) {
      expect(d.posts.map((p) => p.categoryId), ['director', 'deputy']);
    }
    int services(String id) =>
        dirs.firstWhere((d) => d.id == id).services.length;
    expect(services('sg'), 5);
    expect(services('heritage'), 4);
    expect(
      dirs
          .where((d) => d.nameFr.startsWith('Direction '))
          .fold(0, (n, d) => n + d.services.length),
      33,
    );
    expect(
      posts.where((p) => p.titleFr.startsWith('Conseiller technique')).length,
      8,
    );
    expect(posts.map((p) => p.id).toSet().length, posts.length);
    expect(dirs.every((d) => d.arToCheck), isTrue);
  });

  test('every post and person points at something that exists', () {
    final categories = {for (final c in DemoData.categories) c.id};
    final ids = {for (final p in posts) p.id};
    expect(posts.every((p) => categories.contains(p.categoryId)), isTrue);
    for (final p in DemoData.people) {
      expect(dirs.any((d) => d.id == p.directorateId), isTrue, reason: p.id);
      if (p.postId != null) expect(ids, contains(p.postId));
    }
  });

  test('a post is open until someone active holds it', () {
    OpenPost? find(String id, List<Person> people) =>
        openPosts(dirs, people).where((o) => o.post.id == id).firstOrNull;
    Person holder(String id, String post, {bool active = true}) => Person(
      id: id,
      fullName: 'X',
      titleFr: '',
      titleAr: '',
      categoryId: 'director',
      role: Role.director,
      postId: post,
      active: active,
    );
    expect(find('culture-head', const []), isNotNull);
    expect(find('culture-head', [holder('a', 'culture-head')]), isNull);
    expect(
      find('culture-head', [holder('a', 'culture-head', active: false)]),
      isNotNull,
    );
    expect(find('cabinet-inspector', const [])!.seats, 5);
    expect(
      find('cabinet-inspector', [holder('a', 'cabinet-inspector')])!.seats,
      4,
    );
    // Held by the fictional demo people.
    expect(find('arts-head', DemoData.people), isNull);
  });

  test('structure and post survive storage; older records still read', () {
    final d = dirs.first;
    final back = Directorate.fromMap(d.id, d.toMap());
    expect(back.toMap(), d.toMap());
    final old = Directorate.fromMap('x', {'nameFr': 'a', 'nameAr': 'b'});
    expect(old.posts, isEmpty);
    final p = DemoData.people.firstWhere((p) => p.id == 'p-ma');
    expect(Person.fromMap(p.id, p.toMap()).postId, 'arts-head');
    expect(p.copyWith(active: false).postId, 'arts-head');
  });
}

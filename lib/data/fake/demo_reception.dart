import '../models.dart';

/// Fictional agenda and waiting room around [now], for demos and tests.
/// Names are invented; titles such as "Ambassadeur" are generic.
abstract final class DemoReception {
  static const host = 'minister';

  static DateTime _at(DateTime day, int h, [int m = 0]) =>
      DateTime(day.year, day.month, day.day, h, m);

  static List<Appointment> appointments(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    Appointment a(
      String id,
      DateTime day,
      int h,
      int m,
      String name,
      String cat, {
      String? org,
      String? subject,
      int minutes = 30,
      String? location,
    }) => Appointment(
      id: id,
      hostId: host,
      visitorName: name,
      organisation: org,
      categoryId: cat,
      subject: subject,
      start: _at(day, h, m),
      minutes: minutes,
      location: location ?? 'Bureau du Ministre',
      createdBy: 'demo',
    );
    final d = [for (var i = -1; i <= 6; i++) today.add(Duration(days: i))];
    return [
      a(
        'a1',
        d[1],
        9,
        0,
        "S.E. l'Ambassadeur du Japon",
        'diplomat',
        org: 'Ambassade du Japon',
        subject: 'Coopération pour les bibliothèques de Chinguetti',
        minutes: 45,
      ),
      a(
        'a2',
        d[1],
        10,
        0,
        'Mohamed Lemine Ould Sidi',
        'official',
        org: 'Ministère des Affaires étrangères',
        subject: 'Préparation de la semaine culturelle',
      ),
      a(
        'a3',
        d[1],
        11,
        30,
        'Aïcha Mint Brahim',
        'press',
        org: 'Al Akhbar Culture',
        subject: 'Entretien sur le Festival des villes anciennes',
        minutes: 40,
      ),
      a(
        'a4',
        d[1],
        14,
        0,
        'Ensemble Tidinit',
        'artist',
        org: 'Association des musiciens',
        subject: 'Programme du festival',
        minutes: 60,
        location: 'Salle de réunion',
      ),
      a(
        'a5',
        d[1],
        15,
        30,
        'Sidi Ould Ahmed Vall',
        'citizen',
        subject: 'Dossier de restauration d’une maison ancienne',
        minutes: 20,
      ),
      a(
        'a6',
        d[1],
        17,
        0,
        'Délégation de l’UNESCO',
        'vip',
        org: 'UNESCO',
        subject: 'Patrimoine mondial: Ouadane et Oualata',
        minutes: 60,
        location: 'Salle de réunion',
      ),
      a(
        'a7',
        d[0],
        10,
        0,
        'Fatimetou Mint Ely',
        'official',
        org: 'Wilaya de l’Adrar',
        subject: 'Musée régional',
      ),
      a(
        'a8',
        d[2],
        9,
        30,
        'Cheikh Ould Abdallahi',
        'official',
        org: 'Direction du Patrimoine culturel',
        subject: 'Point mensuel',
      ),
      a(
        'a9',
        d[2],
        11,
        0,
        'S.E. l’Ambassadeur d’Espagne',
        'diplomat',
        org: 'Ambassade d’Espagne',
        subject: 'Manuscrits',
        minutes: 45,
      ),
      a(
        'a10',
        d[3],
        10,
        30,
        'Ahmedou Ould Mohamed',
        'artist',
        org: 'Galerie Zeinart',
        subject: 'Exposition de printemps',
      ),
      a(
        'a11',
        d[4],
        16,
        0,
        'Mariem Mint Ahmed',
        'official',
        org: 'Direction des Arts',
        subject: 'Budget des festivals',
      ),
      a(
        'a12',
        d[5],
        9,
        0,
        'Lemrabott Ould Cheikh',
        'press',
        org: 'Radio Mauritanie',
        subject: 'Émission spéciale',
      ),
    ];
  }

  static List<Visit> visits(DateTime now) {
    Visit v(
      String id,
      int minutesAgo,
      String name,
      String cat,
      double rank, {
      String? org,
      String? purpose,
      String? appt,
    }) => Visit(
      id: id,
      hostId: host,
      visitorName: name,
      organisation: org,
      categoryId: cat,
      purpose: purpose,
      appointmentId: appt,
      arrivedAt: now.subtract(Duration(minutes: minutesAgo)),
      rank: rank,
      registeredBy: 'demo',
    );
    return [
      v(
        'v1',
        34,
        'Brahim Ould Mbarek',
        'official',
        1000,
        org: 'Direction de la Culture du Trarza',
        purpose: 'Signature des conventions',
      ),
      v(
        'v2',
        21,
        'Khadijetou Mint Saleck',
        'artist',
        2000,
        org: 'Collectif Teyaret',
        purpose: 'Invitation au vernissage',
      ),
      v(
        'v3',
        9,
        'Yahya Ould Bebaha',
        'citizen',
        3000,
        purpose: 'Demande d’audience',
      ),
    ];
  }
}

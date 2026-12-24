// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Smart Secretariat';

  @override
  String get ministryName => 'Ministère de la Culture';

  @override
  String get cabinetOfMinister => 'Cabinet du Ministre de la Culture';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get enterPin => 'Entrez votre code personnel';

  @override
  String get wrongPin => 'Code incorrect, réessayez';

  @override
  String get deletePinDigit => 'Effacer un chiffre';

  @override
  String pinDigitsEntered(int count) {
    return '$count chiffres saisis sur 4';
  }

  @override
  String get signInTitle => 'Administration';

  @override
  String get signInSubtitle =>
      'Connectez-vous pour gérer l\'annuaire, l\'agenda et les écrans.';

  @override
  String get emailLabel => 'Adresse e-mail';

  @override
  String get passwordLabel => 'Mot de passe';

  @override
  String get signInButton => 'Se connecter';

  @override
  String get signInError => 'E-mail ou mot de passe incorrect';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String welcomeTitle(String name) {
    return 'Bienvenue, $name';
  }

  @override
  String get welcomeBody =>
      'Les fondations sont prêtes. L\'annuaire du personnel arrive à la phase 1.';

  @override
  String sunArcLabel(String time) {
    return 'Course du soleil, $time';
  }

  @override
  String get demoHint => 'Démo : code 1234';

  @override
  String get notAuthorized =>
      'Ce compte n\'a pas encore accès au tableau de bord.';

  @override
  String get directoryTitle => 'Annuaire';

  @override
  String get openDirectory => 'Ouvrir l\'annuaire';

  @override
  String get searchHint => 'Personne, parapheur, réunion';

  @override
  String get allCategories => 'Tous';

  @override
  String get noResults => 'Aucun résultat';

  @override
  String peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes',
      one: '1 personne',
      zero: 'Aucune personne',
    );
    return '$_temp0';
  }

  @override
  String get officeLabel => 'Bureau';

  @override
  String get extensionLabel => 'Poste';

  @override
  String get close => 'Fermer';

  @override
  String get back => 'Retour';

  @override
  String get manageDirectory => 'Gérer l\'annuaire';

  @override
  String get peopleTab => 'Personnes';

  @override
  String get categoriesTab => 'Catégories';

  @override
  String get addPerson => 'Ajouter une personne';

  @override
  String get editPerson => 'Modifier la fiche';

  @override
  String get fullNameLabel => 'Nom complet';

  @override
  String get titleFrLabel => 'Fonction (français)';

  @override
  String get titleArLabel => 'Fonction (arabe)';

  @override
  String get categoryLabel => 'Catégorie';

  @override
  String get directorateLabel => 'Direction';

  @override
  String get noneOption => 'Aucune';

  @override
  String get nobodyOption => 'Personne en particulier';

  @override
  String get choosePhoto => 'Choisir une photo';

  @override
  String get removePhoto => 'Retirer la photo';

  @override
  String get save => 'Enregistrer';

  @override
  String get choose => 'Choisir';

  @override
  String get cancel => 'Annuler';

  @override
  String get edit => 'Modifier';

  @override
  String get activeLabel => 'Visible dans l\'annuaire';

  @override
  String get addCategory => 'Ajouter une catégorie';

  @override
  String get editCategory => 'Modifier la catégorie';

  @override
  String get nameFrLabel => 'Nom (français)';

  @override
  String get nameArLabel => 'Nom (arabe)';

  @override
  String get deleteCategory => 'Supprimer';

  @override
  String get categoryInUse =>
      'Impossible : des personnes sont encore dans cette catégorie.';

  @override
  String get moveUp => 'Monter';

  @override
  String get moveDown => 'Descendre';

  @override
  String get saved => 'Enregistré.';

  @override
  String get photoError =>
      'Cette image n\'a pas pu être lue. Essayez une photo JPG ou PNG.';

  @override
  String get enrolTitle => 'Attribuer cette tablette';

  @override
  String get enrolSubtitle =>
      'Saisissez le code d\'attribution affiché dans le tableau de bord (Comptes).';

  @override
  String get enrolCodeLabel => 'Code d\'attribution';

  @override
  String get enrolButton => 'Attribuer';

  @override
  String get wrongCode => 'Code inconnu. Vérifiez-le dans le tableau de bord.';

  @override
  String get networkError => 'Pas de connexion au serveur. Réessayez.';

  @override
  String get notThisPerson => 'Ce n\'est pas vous ? Changer de personne';

  @override
  String get accountsTitle => 'Comptes et rôles';

  @override
  String get manageAccounts => 'Comptes et rôles';

  @override
  String get addAccount => 'Créer un compte';

  @override
  String get accountKindDevice => 'Tablette\n(code PIN)';

  @override
  String get accountKindDashboard => 'Tableau de bord\n(e-mail)';

  @override
  String get personLabel => 'Personne de l\'annuaire';

  @override
  String get roleLabel => 'Rôle';

  @override
  String get pinLabel => 'Code PIN (4 chiffres)';

  @override
  String get pinFormat => 'Le code PIN doit contenir exactement 4 chiffres.';

  @override
  String get displayNameLabel => 'Nom affiché';

  @override
  String get temporaryPasswordLabel => 'Mot de passe (8 caractères minimum)';

  @override
  String get emailInUse => 'Cette adresse e-mail a déjà un compte.';

  @override
  String get weakPassword => 'Mot de passe trop court (8 caractères minimum).';

  @override
  String get invalidEmail =>
      'Adresse e-mail incomplète. Exemple : nom@culture.gov.mr';

  @override
  String enrolmentCodeIs(String code) {
    return 'Code d\'attribution : $code';
  }

  @override
  String get enrolmentHelp =>
      'Sur la tablette, ouvrez l\'application et saisissez ce code une seule fois.';

  @override
  String get revoke => 'Retirer l\'accès';

  @override
  String revokeConfirm(String name) {
    return 'Retirer l\'accès de $name ? Le compte ne pourra plus se connecter.';
  }

  @override
  String get ministerAddress => 'Monsieur le Ministre';

  @override
  String get roleMinister => 'Ministre';

  @override
  String get roleSecretariat => 'Secrétariat';

  @override
  String get roleReception => 'Accueil';

  @override
  String get roleSecretaryGeneral => 'Secrétaire général';

  @override
  String get roleDirector => 'Directeur';

  @override
  String get roleDeputyDirector => 'Directeur adjoint';

  @override
  String get roleAdviser => 'Conseiller';

  @override
  String get roleChargeDeMission => 'Chargé de mission';

  @override
  String get roleSuperAdmin => 'Super-administrateur';

  @override
  String get navHome => 'Accueil';

  @override
  String get navDirectory => 'Annuaire';

  @override
  String get navManageDirectory => 'Gérer l\'annuaire';

  @override
  String get navAccounts => 'Comptes et rôles';

  @override
  String get goodMorning => 'Bonjour';

  @override
  String get goodEvening => 'Bonsoir';

  @override
  String get homeSubtitle => 'Voici l\'essentiel du cabinet aujourd\'hui.';

  @override
  String get statPeople => 'Personnes dans l\'annuaire';

  @override
  String get statCategories => 'Catégories';

  @override
  String get statAccounts => 'Comptes';

  @override
  String get statTablets => 'Tablettes attribuées';

  @override
  String get quickAccess => 'Accès rapide';

  @override
  String get quickDirectoryBody =>
      'Trouver un responsable, son bureau et son poste.';

  @override
  String get quickManageBody =>
      'Ajouter une personne, une photo, une catégorie.';

  @override
  String get quickAccountsBody =>
      'Créer un compte, attribuer une tablette, changer un rôle.';

  @override
  String get recentlyAdded => 'Dans l\'annuaire';

  @override
  String get seeAll => 'Tout voir';

  @override
  String get directorySubtitle =>
      'Les responsables du ministère, par catégorie.';

  @override
  String get manageSubtitle =>
      'Tenez l\'annuaire à jour : personnes, photos et catégories.';

  @override
  String get accountsSubtitle =>
      'Qui peut se connecter, sur quel appareil et avec quel rôle.';

  @override
  String get colPerson => 'Personne';

  @override
  String get colFunction => 'Fonction';

  @override
  String get colCategory => 'Catégorie';

  @override
  String get colDirectorate => 'Direction';

  @override
  String get colStatus => 'Statut';

  @override
  String get colActions => 'Actions';

  @override
  String get colType => 'Accès';

  @override
  String get colRole => 'Rôle';

  @override
  String get colCode => 'Code tablette';

  @override
  String get statusVisible => 'Visible';

  @override
  String get organHideHint =>
      'Désactivé, l\'organisme disparaît des listes ; rien n\'est supprimé.';

  @override
  String get statusHidden => 'Masqué';

  @override
  String get filterSearchPeople => 'Nom ou fonction';

  @override
  String get filterSearchAccounts => 'Nom ou e-mail';

  @override
  String get menu => 'Menu';

  @override
  String get navAgenda => 'Agenda';

  @override
  String get navVisitors => 'Salle d\'attente';

  @override
  String get navVisitorCategories => 'Catégories';

  @override
  String agendaTitle(String head) {
    return 'Agenda du $head';
  }

  @override
  String get agendaSubtitle =>
      'Les rendez-vous de la semaine, heure par heure.';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get previousWeek => 'Semaine précédente';

  @override
  String get nextWeek => 'Semaine suivante';

  @override
  String get newAppointment => 'Nouveau rendez-vous';

  @override
  String get editAppointment => 'Modifier le rendez-vous';

  @override
  String get noAppointments => 'Aucun rendez-vous';

  @override
  String get visitorNameLabel => 'Nom du visiteur';

  @override
  String get organisationLabel => 'Organisme';

  @override
  String get subjectLabel => 'Objet';

  @override
  String get locationLabel => 'Lieu';

  @override
  String get dateLabel => 'Date';

  @override
  String get timeLabel => 'Heure';

  @override
  String get durationLabel => 'Durée';

  @override
  String get visitorCategoryLabel => 'Catégorie du visiteur';

  @override
  String get reschedule => 'Reporter';

  @override
  String get rescheduleTitle => 'Reporter le rendez-vous';

  @override
  String get cancelAppointment => 'Annuler le rendez-vous';

  @override
  String get markDone => 'Marquer terminé';

  @override
  String get statusDone => 'Terminé';

  @override
  String get statusCancelled => 'Annulé';

  @override
  String get statusUpcoming => 'À venir';

  @override
  String get statusNow => 'En cours';

  @override
  String get defaultLocation => 'Bureau du Ministre';

  @override
  String get visitorsTitle => 'Salle d\'attente';

  @override
  String get visitorsSubtitle =>
      'Les visiteurs arrivés, dans l\'ordre où ils seront reçus.';

  @override
  String get registerVisitor => 'Nouveau visiteur';

  @override
  String get waitingNow => 'En attente';

  @override
  String withMinister(String head) {
    return 'Avec le $head';
  }

  @override
  String get receivedToday => 'Reçus aujourd\'hui';

  @override
  String get admit => 'Faire entrer';

  @override
  String get finishVisit => 'Terminer';

  @override
  String get visitorLeft => 'Parti sans être reçu';

  @override
  String get giveAppointment => 'Donner un rendez-vous';

  @override
  String get emptyQueue => 'Personne n\'attend';

  @override
  String get ministerAvailable => 'Disponible';

  @override
  String get ministerUnavailable => 'Indisponible';

  @override
  String ministerUnavailableLine(String head) {
    return 'Le $head est indisponible.';
  }

  @override
  String get availabilityHint =>
      'Touchez pour changer. Indisponible : seules les arrivées VIP et diplomates vous alertent.';

  @override
  String nobodyWithMinister(String head) {
    return 'Le $head est disponible.';
  }

  @override
  String get withoutAppointment => 'Sans rendez-vous';

  @override
  String get linkAppointment => 'A un rendez-vous aujourd\'hui';

  @override
  String get purposeLabel => 'Motif de la visite';

  @override
  String get dragToReorder => 'Faites glisser pour changer l\'ordre';

  @override
  String get later => 'Plus tard';

  @override
  String get notices => 'Alertes';

  @override
  String get noNotices => 'Aucune alerte.';

  @override
  String get noticeInformVisitor => 'Pensez à prévenir le visiteur.';

  @override
  String get visitorCategoriesTitle => 'Catégories de visiteurs';

  @override
  String get visitorCategoriesSubtitle =>
      'La priorité et l\'alerte de chaque catégorie de visiteur.';

  @override
  String get addVisitorCategory => 'Ajouter une catégorie';

  @override
  String get editVisitorCategory => 'Modifier la catégorie';

  @override
  String get priorityLabel => 'Priorité';

  @override
  String get alertLabel => 'Alerte au Ministre';

  @override
  String get alertStandard => 'Normale';

  @override
  String get alertPriority => 'Prioritaire';

  @override
  String get alertSpecial => 'Spéciale';

  @override
  String get alertStandardHelp =>
      'Le visiteur apparaît dans la salle d\'attente.';

  @override
  String get alertPriorityHelp =>
      'Bandeau visible sur la tablette du Ministre.';

  @override
  String get alertSpecialHelp =>
      'Alerte plein écran, même en « Ne pas déranger ».';

  @override
  String get bypassDndLabel => 'Passe outre « Ne pas déranger »';

  @override
  String get notifyRescheduleLabel =>
      'Prévenir le secrétariat si le rendez-vous est reporté';

  @override
  String get colOptions => 'Options';

  @override
  String get statWaiting => 'En attente';

  @override
  String get statAppointmentsToday => 'Rendez-vous du jour';

  @override
  String get nextAppointment => 'Prochain rendez-vous';

  @override
  String get noMoreAppointments => 'Plus de rendez-vous aujourd\'hui.';

  @override
  String get quickAgendaBody => 'Les rendez-vous de la semaine.';

  @override
  String get quickVisitorsBody => 'Enregistrer et suivre les visiteurs.';

  @override
  String get queueFirst => 'Prochain à entrer';

  @override
  String get dismiss => 'Fermer';

  @override
  String get visitorRegistered => 'Visiteur enregistré.';

  @override
  String get chooseCategory => 'Choisissez une catégorie';

  @override
  String get dayView => 'Jour';

  @override
  String get weekView => 'Semaine';

  @override
  String appointmentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rendez-vous',
      one: '1 rendez-vous',
      zero: 'Aucun rendez-vous',
    );
    return '$_temp0';
  }

  @override
  String hoursMinutes(int hours, String minutes) {
    return '$hours h $minutes';
  }

  @override
  String minutesShort(int count) {
    return '$count min';
  }

  @override
  String waitingFor(String duration) {
    return 'Attend depuis $duration';
  }

  @override
  String arrivedAt(String time) {
    return 'Arrivé à $time';
  }

  @override
  String appointmentAt(String time) {
    return 'Rendez-vous à $time';
  }

  @override
  String rescheduledFrom(String time) {
    return 'Reporté, prévu à l\'origine $time';
  }

  @override
  String cancelAppointmentConfirm(String name) {
    return 'Annuler le rendez-vous avec $name ?';
  }

  @override
  String arrivalTitle(String category) {
    return 'Arrivée · $category';
  }

  @override
  String arrivalBody(String name) {
    return '$name vient d\'arriver à la réception.';
  }

  @override
  String noticeRescheduled(String head, String name, String from, String to) {
    return 'Le $head a déplacé le rendez-vous avec $name du $from au $to.';
  }

  @override
  String noticeCancelled(String head, String name, String from) {
    return 'Le $head a annulé le rendez-vous avec $name prévu le $from.';
  }

  @override
  String inDuration(String duration) {
    return 'dans $duration';
  }

  @override
  String unreadNotices(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alertes non lues',
      one: '1 alerte non lue',
      zero: 'Aucune alerte non lue',
    );
    return '$_temp0';
  }

  @override
  String queuePosition(int n) {
    return 'Rang $n dans la file';
  }

  @override
  String get bypassDndShort => 'Même en « Ne pas déranger »';

  @override
  String get notifyRescheduleShort => 'Secrétariat prévenu des reports';

  @override
  String get summon => 'Convoquer';

  @override
  String get urgencyLabel => 'Urgence';

  @override
  String get urgencyNormal => 'Normale';

  @override
  String get urgencyUrgent => 'Urgente';

  @override
  String get urgencyImmediate => 'Immédiate';

  @override
  String get summonNote => 'Message (facultatif)';

  @override
  String get sendSummon => 'Convoquer';

  @override
  String get summonSent => 'Convocation envoyée.';

  @override
  String get navSummons => 'Convocations';

  @override
  String get summonsTitle => 'Convocations';

  @override
  String summonsSubtitle(String head) {
    return 'Les personnes appelées au bureau du $head aujourd\'hui.';
  }

  @override
  String summonAlertTitle(String head) {
    return 'Convocation du $head';
  }

  @override
  String summonAlertBody(String head) {
    return 'Vous êtes attendu au bureau du $head.';
  }

  @override
  String get replyComing => 'J\'arrive';

  @override
  String get replyDelayed => 'Dans 10 minutes';

  @override
  String get replyUnavailable => 'Indisponible';

  @override
  String get summonStatusSent => 'Envoyée';

  @override
  String get summonStatusComing => 'En route';

  @override
  String get summonStatusUnavailable => 'Indisponible';

  @override
  String get summonStatusArrived => 'Arrivé';

  @override
  String get summonStatusCancelled => 'Annulée';

  @override
  String get markArrived => 'Marquer arrivé';

  @override
  String get withdrawSummon => 'Retirer';

  @override
  String get noSummons => 'Aucune convocation';

  @override
  String get openSummons => 'En cours';

  @override
  String get pastSummons => 'Terminées';

  @override
  String quickSummonsBody(String head) {
    return 'Appeler un responsable au bureau du $head.';
  }

  @override
  String get summonFromDirectory => 'Choisissez une personne dans l\'annuaire.';

  @override
  String get summonReplyTitle => 'Réponse à la convocation';

  @override
  String summonTitle(String name) {
    return 'Convoquer $name';
  }

  @override
  String summonStatusDelayed(int minutes) {
    return 'Dans $minutes min';
  }

  @override
  String sentAt(String time) {
    return 'Envoyée à $time';
  }

  @override
  String summonFrom(String name) {
    return 'De la part de $name';
  }

  @override
  String summonReplyBody(String name, String status) {
    return '$name : $status';
  }

  @override
  String get upNext => 'Programme du jour';

  @override
  String get noMoreToday => 'Plus de rendez-vous';

  @override
  String get now => 'En cours';

  @override
  String get navMySpace => 'Mon espace';

  @override
  String get navAudiences => 'Audiences';

  @override
  String get mySpaceSubtitle =>
      'Votre profil, votre disponibilité et vos demandes.';

  @override
  String get myStatus => 'Ma disponibilité';

  @override
  String get presenceOffice => 'Au bureau';

  @override
  String get presenceMeeting => 'En réunion';

  @override
  String get presenceAway => 'Absent';

  @override
  String get presenceUnknown => 'Disponibilité inconnue';

  @override
  String get changePhoto => 'Changer ma photo';

  @override
  String get photoPending => 'Nouvelle photo en attente de validation';

  @override
  String get photoPendingShort => 'En validation';

  @override
  String get withdraw => 'Retirer';

  @override
  String get photoSent => 'Photo envoyée au secrétariat pour validation.';

  @override
  String get myCalls => 'Convocations';

  @override
  String get noCallsToday => 'Aucune convocation';

  @override
  String get requestAudience => 'Demander une audience';

  @override
  String get requestAudienceBody =>
      'Un entretien au bureau, avec un ou deux horaires souhaités.';

  @override
  String get myRequests => 'Mes demandes';

  @override
  String get noRequests => 'Aucune demande';

  @override
  String get audienceSubject => 'Objet de l\'audience';

  @override
  String get audienceSubjectHint => 'Ex. : validation du programme du festival';

  @override
  String get audienceUrgent => 'Urgent';

  @override
  String get audienceNormal => 'Normal';

  @override
  String get audienceDuration => 'Durée souhaitée';

  @override
  String get preferredTimes => 'Moments possibles';

  @override
  String get addTime => 'Ajouter un moment';

  @override
  String get sendRequest => 'Envoyer';

  @override
  String requestSent(String head) {
    return 'Demande envoyée au $head.';
  }

  @override
  String get audiencePending => 'En attente';

  @override
  String get audienceAccepted => 'Acceptée';

  @override
  String get audienceProposed => 'Autre moment';

  @override
  String get audienceDeclined => 'Refusée';

  @override
  String get audienceCancelled => 'Retirée';

  @override
  String acceptedFor(String when) {
    return 'Reçu le $when';
  }

  @override
  String proposedFor(String when) {
    return 'Proposé : $when';
  }

  @override
  String noteFrom(String name) {
    return 'Note de $name';
  }

  @override
  String get confirmTime => 'Confirmer';

  @override
  String get askAnotherTime => 'Autre moment';

  @override
  String get cancelRequest => 'Retirer la demande';

  @override
  String get accept => 'Accepter';

  @override
  String get proposeTime => 'Autre moment';

  @override
  String get decline => 'Refuser';

  @override
  String get optionalNote => 'Note (facultative)';

  @override
  String get optionalNoteHint => 'Visible par la personne';

  @override
  String get chooseTime => 'Choisir le moment';

  @override
  String get otherTime => 'Autre moment…';

  @override
  String get acceptAudienceTitle => 'Accepter l\'audience';

  @override
  String get proposeAudienceTitle => 'Proposer un autre moment';

  @override
  String get declineAudienceTitle => 'Refuser l\'audience';

  @override
  String get audiencesSubtitle =>
      'Voir le Ministre, ou réunir des collègues et des organismes sous tutelle.';

  @override
  String get toDecide => 'À traiter';

  @override
  String get answered => 'Traitées';

  @override
  String get noPendingAudiences => 'Aucune demande en attente';

  @override
  String requestedAt(String when) {
    return 'Demandé $when';
  }

  @override
  String get newAudienceAlert => 'Demande d\'audience';

  @override
  String get audienceAnswerAlert => 'Réponse à votre demande';

  @override
  String audienceAcceptedBody(String when) {
    return 'Votre audience est confirmée : $when.';
  }

  @override
  String audienceProposedBody(String head, String when) {
    return 'Le $head propose : $when.';
  }

  @override
  String get audienceDeclinedBody => 'Votre demande n\'a pas été retenue.';

  @override
  String get photosToApprove => 'Photos à valider';

  @override
  String get approve => 'Valider';

  @override
  String get reject => 'Refuser';

  @override
  String get statPendingAudiences => 'Audiences';

  @override
  String get requesterAsks => 'Demande un autre moment';

  @override
  String currentlyAway(String name) {
    return '$name est absent(e) actuellement.';
  }

  @override
  String currentlyInMeeting(String name) {
    return '$name est en réunion actuellement.';
  }

  @override
  String get audiencesTitle => 'Audiences et réunions';

  @override
  String get navInstructions => 'Instructions';

  @override
  String instructionsSubtitle(String head) {
    return 'Ce que le $head a demandé, et où en est chacun.';
  }

  @override
  String get newInstruction => 'Nouvelle instruction';

  @override
  String get instructionTitle => 'Instruction';

  @override
  String get instructionTitleHint =>
      'Ex. : préparer la note sur le budget 2027';

  @override
  String get instructionDetails => 'Précisions (facultatif)';

  @override
  String get recipients => 'Destinataires';

  @override
  String get dueDate => 'Échéance';

  @override
  String get noDueDate => 'Sans échéance';

  @override
  String get setDueDate => 'Fixer l\'échéance';

  @override
  String get priorityNormal => 'Normale';

  @override
  String get priorityHigh => 'Importante';

  @override
  String get priorityUrgent => 'Urgente';

  @override
  String get send => 'Envoyer';

  @override
  String get instructionSent => 'Instruction envoyée.';

  @override
  String get insSent => 'Envoyée';

  @override
  String get insAcknowledged => 'Reçue';

  @override
  String get insInProgress => 'En cours';

  @override
  String get insBlocked => 'Bloquée';

  @override
  String get insDone => 'Terminée';

  @override
  String get insValidated => 'Validée';

  @override
  String get insCancelled => 'Retirée';

  @override
  String get late => 'En retard';

  @override
  String dueOn(String when) {
    return 'Pour le $when';
  }

  @override
  String get toValidate => 'À valider';

  @override
  String get lateSection => 'En retard';

  @override
  String get openSection => 'En cours';

  @override
  String get closedSection => 'Validées';

  @override
  String get validate => 'Valider';

  @override
  String get sendBack => 'Renvoyer';

  @override
  String get sendBackTitle => 'Renvoyer l\'instruction';

  @override
  String get reason => 'Motif';

  @override
  String get myInstructions => 'Mes instructions';

  @override
  String get noInstructions => 'Aucune instruction pour le moment.';

  @override
  String get acknowledge => 'Bien reçu';

  @override
  String get markInProgress => 'En cours';

  @override
  String get markBlocked => 'Bloqué';

  @override
  String get progressNoteTitle => 'Où en êtes-vous ?';

  @override
  String progressNoteHint(String head) {
    return 'Un mot pour le $head (facultatif)';
  }

  @override
  String get blockedReason => 'Qu\'est-ce qui bloque ?';

  @override
  String newInstructionAlert(String head) {
    return 'Nouvelle instruction du $head';
  }

  @override
  String get instructionUpdateAlert => 'Suivi des instructions';

  @override
  String instructionUpdateBody(String name, String status) {
    return '$name : $status';
  }

  @override
  String get dueSoonAlert => 'Échéance proche';

  @override
  String sentBackLabel(String note) {
    return 'Renvoyée : $note';
  }

  @override
  String get statOpenInstructions => 'Instructions en cours';

  @override
  String get withdrawInstruction => 'Retirer l\'instruction';

  @override
  String get noOpenInstructions => 'Rien en attente';

  @override
  String get chooseRecipients => 'Choisissez au moins une personne.';

  @override
  String get reportDone => 'Instructions terminées';

  @override
  String get quickAudiencesBody =>
      'Traiter les demandes d’audience des collaborateurs.';

  @override
  String quickInstructionsBody(String head) {
    return 'Suivre ce que le $head a demandé.';
  }

  @override
  String get appointmentCancelledTitle => 'Rendez-vous annulé';

  @override
  String get undo => 'Rétablir';

  @override
  String get hideCancelled => 'Masquer les annulés';

  @override
  String showCancelled(int count) {
    return 'Voir les annulés ($count)';
  }

  @override
  String get errVisitorName => 'Saisissez le nom du visiteur.';

  @override
  String get errFullName => 'Saisissez le prénom et le nom.';

  @override
  String get errTitleFr => 'Saisissez la fonction en français.';

  @override
  String get errTitleAr => 'Saisissez la fonction en arabe.';

  @override
  String get errCategory => 'Choisissez une catégorie.';

  @override
  String get errNameFr => 'Saisissez le nom en français.';

  @override
  String get errNameAr => 'Saisissez le nom en arabe.';

  @override
  String get errDevicePerson =>
      'Choisissez la personne qui utilisera cette tablette.';

  @override
  String get errDisplayName => 'Saisissez le nom affiché sur ce compte.';

  @override
  String get errEmailEmpty => 'Saisissez l\'adresse e-mail.';

  @override
  String get errPasswordEmpty => 'Saisissez le mot de passe.';

  @override
  String get errCodeEmpty =>
      'Saisissez le code affiché dans le tableau de bord.';

  @override
  String get pinLocked => 'Trop d\'essais. Réessayez dans une minute.';

  @override
  String get accountFailed => 'Le compte n\'a pas pu être créé. Réessayez.';

  @override
  String get notifToHandle => 'À traiter';

  @override
  String get notifNew => 'Nouveau';

  @override
  String get markAllRead => 'Tout lu';

  @override
  String notifPhoto(String name) {
    return '$name propose une nouvelle photo';
  }

  @override
  String notifAudience(String name) {
    return '$name demande une audience';
  }

  @override
  String notifInstructionDone(String name) {
    return '$name a terminé une instruction';
  }

  @override
  String get notifAllClear => 'Tout est à jour';

  @override
  String get remove => 'Supprimer';

  @override
  String get removeAll => 'Tout supprimer';

  @override
  String removedToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count supprimés',
      one: 'Supprimé',
    );
    return '$_temp0';
  }

  @override
  String get notifOpen => 'Ouvrir';

  @override
  String notifCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments',
      one: '1 élément',
      zero: 'Rien de nouveau',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'À l\'instant';

  @override
  String minutesAgo(int count) {
    return 'Il y a $count min';
  }

  @override
  String pageRange(int from, int to, int total) {
    return '$from–$to sur $total';
  }

  @override
  String showMore(int count) {
    return 'Afficher $count de plus';
  }

  @override
  String get navMeetings => 'Réunions';

  @override
  String get meetingsSubtitle =>
      'Convoquer, suivre les réponses, noter les décisions.';

  @override
  String get newMeeting => 'Nouvelle réunion';

  @override
  String get editMeeting => 'Modifier la réunion';

  @override
  String get upcomingMeetings => 'À venir';

  @override
  String get pastMeetings => 'Passées';

  @override
  String get liveNow => 'En cours';

  @override
  String get noMeetings => 'Aucune réunion prévue';

  @override
  String get meetingTitleLabel => 'Objet de la réunion';

  @override
  String get meetingTitleHint =>
      'Ex. Préparation du Festival des villes anciennes';

  @override
  String get meetingAgendaLabel => 'Ordre du jour (un point par ligne)';

  @override
  String get meetingWhen => 'Date et heure';

  @override
  String get participants => 'Participants';

  @override
  String get convene => 'Convoquer';

  @override
  String get meetingSaved =>
      'Réunion enregistrée : les invitations sont parties.';

  @override
  String get errMeetingTitle => 'Saisissez l\'objet de la réunion.';

  @override
  String get errMeetingInvitees => 'Choisissez au moins un participant.';

  @override
  String get responsePending => 'Sans réponse';

  @override
  String get responsePresent => 'Présent';

  @override
  String get responseAbsent => 'Absent';

  @override
  String get responseRepresented => 'Représenté';

  @override
  String representedBy(String name) {
    return 'Représenté par $name';
  }

  @override
  String get delegateTitle => 'Fonction';

  @override
  String get delegateHint => 'Nom et fonction';

  @override
  String get yourAnswer => 'Votre réponse';

  @override
  String get agendaSection => 'Ordre du jour';

  @override
  String get decisions => 'Décisions';

  @override
  String get addDecision => 'Ajouter une décision';

  @override
  String get decisionText => 'Décision';

  @override
  String get decisionOwner => 'Responsable (facultatif)';

  @override
  String get sendAsInstruction => 'L\'envoyer aussi comme instruction';

  @override
  String get sentAsInstruction => 'Envoyée comme instruction';

  @override
  String get closeMinutes => 'Clore la réunion';

  @override
  String get meetingClosed => 'Réunion close';

  @override
  String get minutesButton => 'Compte rendu';

  @override
  String get minutesTitle => 'Compte rendu de réunion';

  @override
  String get minutesDraft => 'Provisoire';

  @override
  String get minutesChair => 'Le président de séance';

  @override
  String get minutesSecretary => 'Le secrétaire de séance';

  @override
  String get minutesFile => 'compte-rendu';

  @override
  String get minutesShare => 'Partager';

  @override
  String get cancelMeeting => 'Annuler la réunion';

  @override
  String get meetingCancelled => 'Annulée';

  @override
  String get noDecisions => 'Aucune décision';

  @override
  String get meetingInvitation => 'Invitation à une réunion';

  @override
  String meetingSoon(int minutes) {
    return 'Réunion dans $minutes min';
  }

  @override
  String meetingAnswer(String name, String answer) {
    return '$name : $answer';
  }

  @override
  String get myMeetings => 'Mes réunions';

  @override
  String get errDecisionText => 'Écrivez la décision.';

  @override
  String cancelMeetingConfirm(String title) {
    return 'Annuler « $title » ? Les participants le verront.';
  }

  @override
  String get meetingAnswers => 'Réponses';

  @override
  String get meetingChair => 'Convoquée par';

  @override
  String chairedBy(String name) {
    return 'Convoquée par $name';
  }

  @override
  String meetingStartsIn(String when) {
    return 'Commence $when';
  }

  @override
  String get meetingAnswerAlert => 'Réponse à une convocation';

  @override
  String get meetingCancelledAlert => 'Réunion annulée';

  @override
  String get meetingMovedAlert => 'Réunion déplacée';

  @override
  String get navAudit => 'Journal';

  @override
  String get auditSubtitle =>
      'Qui a fait quoi, et quand. Rien ne peut y être modifié.';

  @override
  String get navDevices => 'Appareils';

  @override
  String get devicesSubtitle => 'Les tablettes du cabinet, en direct.';

  @override
  String get navSettings => 'Réglages';

  @override
  String get settingsSubtitle => 'Ce qui vaut pour toute l\'installation.';

  @override
  String get auditAll => 'Tout';

  @override
  String get auditToday => 'Aujourd\'hui';

  @override
  String get auditYesterday => 'Hier';

  @override
  String auditTodayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions aujourd\'hui',
      one: '1 action aujourd\'hui',
      zero: 'Aucune action aujourd\'hui',
    );
    return '$_temp0';
  }

  @override
  String auditPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'par $count personnes',
      one: 'par 1 personne',
    );
    return '$_temp0';
  }

  @override
  String get auditSearch => 'Rechercher';

  @override
  String get auditEmpty => 'Aucune action';

  @override
  String get areaAgenda => 'Agenda';

  @override
  String get areaReception => 'Accueil';

  @override
  String get areaSummons => 'Convocations';

  @override
  String get areaAudiences => 'Audiences';

  @override
  String get areaInstructions => 'Instructions';

  @override
  String get areaMeetings => 'Réunions';

  @override
  String get areaDirectory => 'Annuaire';

  @override
  String get areaAccounts => 'Comptes';

  @override
  String get areaSettings => 'Réglages';

  @override
  String get auditAppointmentSaved => 'a enregistré un rendez-vous';

  @override
  String get auditAppointmentMoved => 'a déplacé un rendez-vous';

  @override
  String get auditAppointmentCancelled => 'a annulé un rendez-vous';

  @override
  String get auditVisitorRegistered => 'a enregistré un visiteur';

  @override
  String get auditVisitorAdmitted => 'a fait entrer un visiteur';

  @override
  String get auditQueueReordered => 'a réordonné la salle d\'attente';

  @override
  String get auditSummonSent => 'a convoqué';

  @override
  String get auditSummonWithdrawn => 'a retiré une convocation';

  @override
  String get auditAudienceRequested => 'a demandé une audience';

  @override
  String get auditAudienceAccepted => 'a accordé une audience';

  @override
  String get auditAudienceProposed => 'a proposé un autre moment';

  @override
  String get auditAudienceDeclined => 'a refusé une audience';

  @override
  String get auditInstructionSent => 'a donné une instruction';

  @override
  String get auditInstructionValidated => 'a validé une instruction';

  @override
  String get auditInstructionSentBack => 'a renvoyé une instruction';

  @override
  String get auditInstructionWithdrawn => 'a retiré une instruction';

  @override
  String get auditMeetingConvened => 'a convoqué une réunion';

  @override
  String get auditMeetingEdited => 'a modifié une réunion';

  @override
  String get auditMeetingCancelled => 'a annulé une réunion';

  @override
  String get auditMeetingClosed => 'a clos une réunion';

  @override
  String get auditDecisionRecorded => 'a noté une décision';

  @override
  String get auditPersonSaved => 'a mis à jour une fiche';

  @override
  String get auditPersonArchived => 'a masqué une fiche';

  @override
  String get auditPhotoApproved => 'a approuvé une photo';

  @override
  String get auditPhotoRejected => 'a refusé une photo';

  @override
  String get auditAccountCreated => 'a créé un compte';

  @override
  String get auditRoleChanged => 'a changé un rôle';

  @override
  String get auditAccountRevoked => 'a retiré un accès';

  @override
  String get auditCategorySaved => 'a modifié une catégorie de visiteurs';

  @override
  String get auditSettingsChanged => 'a modifié les réglages';

  @override
  String devicesOnline(int online, int total) {
    return '$online en ligne sur $total';
  }

  @override
  String get deviceOnline => 'En ligne';

  @override
  String deviceOffline(String since) {
    return 'Hors ligne depuis $since';
  }

  @override
  String get devicesEmpty => 'Aucune tablette connectée';

  @override
  String get devicesHint =>
      'Une tablette apparaît ici dès sa première connexion. Elle se signale chaque minute tant que l\'application est ouverte.';

  @override
  String get addTablet => 'Ajouter une tablette';

  @override
  String deviceVersion(String id) {
    return 'Version $id';
  }

  @override
  String get settingsMinistry => 'Ministère';

  @override
  String get settingsMinistryHint => 'Affiché dans le menu et sur l\'accueil.';

  @override
  String get ministryFrLabel => 'Nom en français';

  @override
  String get ministryArLabel => 'Nom en arabe';

  @override
  String get settingsMeetings => 'Réunions';

  @override
  String get roomsLabel => 'Lieux proposés';

  @override
  String get roomsHint => 'Un appui suffit pour les choisir en convoquant.';

  @override
  String get addRoom => 'Ajouter un lieu';

  @override
  String get roomName => 'Nom du lieu';

  @override
  String get reminderLabel => 'Rappel avant la réunion';

  @override
  String get settingsVoice => 'Annonces vocales';

  @override
  String get voiceLabel => 'Annoncer à voix haute';

  @override
  String get voiceHint =>
      'Visiteurs prioritaires et convocations sont annoncés par la tablette, en plus du carillon.';

  @override
  String get settingsSaved => 'Réglages enregistrés';

  @override
  String get errEndAfterStart => 'La fin doit venir après le début.';

  @override
  String get errMinistryName => 'Saisissez le nom du ministère.';

  @override
  String get auditMeetingRequested => 'a demandé une réunion';

  @override
  String get auditOrganSaved => 'a mis à jour un organisme';

  @override
  String get organsTitle => 'Organismes sous tutelle';

  @override
  String get navOrgans => 'Organismes';

  @override
  String get organsSubtitle =>
      'Les organismes rattachés au ministère, leurs responsables et contacts.';

  @override
  String get addOrgan => 'Nouvel organisme';

  @override
  String get editOrgan => 'Modifier l\'organisme';

  @override
  String get organNameFr => 'Nom en français';

  @override
  String get organNameAr => 'Nom en arabe';

  @override
  String get organShort => 'Sigle';

  @override
  String get organHead => 'Responsable';

  @override
  String get organHeadTitle => 'Fonction du responsable';

  @override
  String get organPhone => 'Téléphone';

  @override
  String get organContacts => 'Autres contacts';

  @override
  String get addContact => 'Ajouter un contact';

  @override
  String get contactName => 'Nom';

  @override
  String get contactTitle => 'Fonction';

  @override
  String get errOrganName => 'Saisissez le nom de l\'organisme.';

  @override
  String get organSaved => 'Organisme enregistré';

  @override
  String get noOrgans => 'Aucun organisme';

  @override
  String get outsideGuests => 'Invités extérieurs';

  @override
  String get outsideHint =>
      'Hors ministère, sans l\'application : le secrétariat les prévient.';

  @override
  String get bodiesLabel => 'Organismes concernés';

  @override
  String get addGuest => 'Ajouter un invité';

  @override
  String get requestMeeting => 'Demander une réunion';

  @override
  String get requestMeetingHint =>
      'Avec des collègues ou des organismes, à une date proposée.';

  @override
  String get meetingRequestBadge => 'Demande de réunion';

  @override
  String get newMeetingRequestAlert => 'Demande de réunion';

  @override
  String get urgentMeetingRequest => 'Demande de réunion urgente';

  @override
  String meetingRequestAcceptedBody(String when) {
    return 'Votre réunion est convoquée : $when.';
  }

  @override
  String get acceptMeetingTitle => 'Convoquer cette réunion';

  @override
  String get convokeAction => 'Convoquer';

  @override
  String get attendeesWanted => 'Collègues à inviter';

  @override
  String get meetingRequestSubjectHint =>
      'Ex. Couverture médiatique de la Semaine du livre';

  @override
  String get errMeetingSubject => 'Indiquez l\'objet de la réunion.';

  @override
  String organPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contacts',
      one: '1 contact',
      zero: 'Aucun contact',
    );
    return '$_temp0';
  }

  @override
  String get callOrgan => 'Appeler';

  @override
  String notifMeetingRequest(String name) {
    return '$name demande une réunion';
  }

  @override
  String get navBrief => 'Point du jour';

  @override
  String get briefSubtitle => 'Ce qui compte aujourd\'hui, en un coup d\'œil.';

  @override
  String get briefOpen => 'Point du jour';

  @override
  String get briefListen => 'Écouter le point';

  @override
  String get briefStop => 'Arrêter';

  @override
  String briefVip(int count) {
    return 'dont $count VIP';
  }

  @override
  String briefMeetings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count réunions',
      one: '1 réunion',
      zero: 'Aucune réunion',
    );
    return '$_temp0';
  }

  @override
  String briefDecideCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sujets attendent votre décision',
      one: '1 sujet attend votre décision',
      zero: 'Rien n\'attend votre décision',
    );
    return '$_temp0';
  }

  @override
  String briefLateCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instructions en retard',
      one: '1 instruction en retard',
      zero: 'Aucune instruction en retard',
    );
    return '$_temp0';
  }

  @override
  String get briefFactAppointments => 'Rendez-vous';

  @override
  String get briefFactVip => 'VIP';

  @override
  String get briefFactMeetings => 'Réunions';

  @override
  String get briefFactDecide => 'À décider';

  @override
  String get briefFactLate => 'En retard';

  @override
  String get briefProgramme => 'Programme du jour';

  @override
  String get briefToDecide => 'À décider';

  @override
  String get briefFollowUp => 'Suivi des instructions';

  @override
  String get briefNoProgramme => 'Journée libre';

  @override
  String get briefCalm =>
      'Rien n\'attend votre décision, aucun retard. Belle journée.';

  @override
  String get briefNothingLate => 'Aucun retard, rien à rendre aujourd\'hui.';

  @override
  String get briefToValidate => 'À valider';

  @override
  String get briefDecisionToAssign => 'Décision à confier';

  @override
  String briefLateBy(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'En retard de $days jours',
      one: 'En retard d\'1 jour',
      zero: 'En retard depuis aujourd\'hui',
    );
    return '$_temp0';
  }

  @override
  String briefDueAt(String time) {
    return 'À rendre à $time';
  }

  @override
  String get briefMeetingTag => 'Réunion';

  @override
  String get briefDone => 'Terminé';

  @override
  String get briefNow => 'En cours';

  @override
  String briefSpeechDay(String items) {
    return 'Aujourd\'hui : $items.';
  }

  @override
  String get reportTitle => 'Rapport hebdomadaire';

  @override
  String get reportKeyFigures => 'Chiffres clés';

  @override
  String get reportWeekMeetings => 'Réunions de la semaine';

  @override
  String get reportLate => 'Instructions en retard';

  @override
  String get reportUpcoming => 'Agenda des sept prochains jours';

  @override
  String get reportAppointments => 'Audiences tenues';

  @override
  String get reportVip => 'dont visites VIP et diplomatiques';

  @override
  String get reportVisitors => 'Visiteurs reçus';

  @override
  String get reportWait => 'Attente moyenne en salle';

  @override
  String get reportMeetingsHeld => 'Réunions tenues';

  @override
  String get reportDecisions => 'Décisions prises en réunion';

  @override
  String get reportGiven => 'Instructions données';

  @override
  String get reportOnTime => 'Terminées dans les délais';

  @override
  String get reportLateCount => 'Instructions en retard';

  @override
  String get reportRequests => 'Demandes reçues / traitées';

  @override
  String get reportSummons => 'Convocations envoyées';

  @override
  String get reportSummonAnswer => 'Délai moyen de réponse';

  @override
  String get reportColDate => 'Date';

  @override
  String get reportColSubject => 'Objet';

  @override
  String get reportColPeople => 'Participants';

  @override
  String get reportColDecisions => 'Décisions';

  @override
  String get reportColOwner => 'Responsable';

  @override
  String get reportColDue => 'Échéance';

  @override
  String get reportColLate => 'Retard';

  @override
  String get reportColVisitor => 'Visiteur';

  @override
  String get reportColCategory => 'Catégorie';

  @override
  String get reportNone => 'Aucun élément';

  @override
  String reportFooter(String date) {
    return 'Document interne · généré le $date';
  }

  @override
  String reportDays(int days) {
    return '$days j';
  }

  @override
  String get reportButton => 'Rapport hebdo';

  @override
  String get reportReady => 'Le rapport de la semaine est prêt.';

  @override
  String get reportOpen => 'Voir le rapport';

  @override
  String get reportPreparing => 'Préparation du document…';

  @override
  String get reportFile => 'rapport-hebdomadaire';

  @override
  String get reportPrint => 'Imprimer';

  @override
  String get reportDownload => 'Télécharger';

  @override
  String get navFolders => 'Courrier à signer';

  @override
  String get foldersSubtitle =>
      'Les parapheurs papier, de l\'arrivée à la signature.';

  @override
  String get foldersToSign => 'À signer';

  @override
  String get foldersToHandBack => 'À rendre';

  @override
  String get foldersDone => 'Rendus';

  @override
  String foldersWaitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parapheurs attendent votre signature',
      one: '1 parapheur attend votre signature',
      zero: 'Aucun parapheur à signer',
    );
    return '$_temp0';
  }

  @override
  String foldersVeryUrgentCount(int count) {
    return 'dont $count très urgent';
  }

  @override
  String foldersLateCount(int count) {
    return '$count en retard';
  }

  @override
  String get folderPriorityNormal => 'Normal';

  @override
  String get folderPriorityUrgent => 'Urgent';

  @override
  String get folderPriorityVeryUrgent => 'Très urgent';

  @override
  String folderWaitingSince(String time) {
    return 'En attente depuis $time';
  }

  @override
  String folderDueOn(String date) {
    return 'Pour le $date';
  }

  @override
  String folderDueToday(String time) {
    return 'Pour aujourd\'hui, $time';
  }

  @override
  String get folderOverdue => 'En retard';

  @override
  String get folderSign => 'Marquer signé';

  @override
  String get folderReturn => 'Retourner';

  @override
  String get folderWant => 'Apportez-le moi';

  @override
  String get folderWantedSent => 'Demande envoyée au secrétariat';

  @override
  String folderWanted(String head) {
    return 'Le $head le demande';
  }

  @override
  String get folderBrought => 'C\'est fait';

  @override
  String get folderHandBack => 'Rendu';

  @override
  String get folderReopen => 'Remettre à signer';

  @override
  String get folderReturnTitle => 'Retourner sans signer';

  @override
  String get folderRemarkLabel => 'Remarque pour la direction';

  @override
  String get folderRemarkHint => 'Ce qu\'il faut revoir (facultatif)';

  @override
  String folderStatusWaiting(String head) {
    return 'Chez le $head';
  }

  @override
  String get folderStatusSigned => 'Signé · à rendre';

  @override
  String get folderStatusReturned => 'Retourné · à rendre';

  @override
  String get folderStatusHandedBack => 'Rendu';

  @override
  String get folderReadyToCollect => 'Signé · à récupérer au secrétariat';

  @override
  String get folderBackToYou => 'Retourné avec une remarque · à récupérer';

  @override
  String get myFoldersTitle => 'Parapheurs de ma direction';

  @override
  String get folderNew => 'Nouveau parapheur';

  @override
  String get folderEditTitle => 'Modifier le parapheur';

  @override
  String get folderSubject => 'Objet';

  @override
  String get folderSubjectHint => 'Ex. Arrêté portant nomination…';

  @override
  String get folderFrom => 'Envoyé par';

  @override
  String get folderPriority => 'Priorité';

  @override
  String get folderDue => 'À signer avant';

  @override
  String get folderDueNone => 'Pas de date';

  @override
  String get folderDueTodayChip => 'Aujourd\'hui';

  @override
  String get folderDueTomorrow => 'Demain';

  @override
  String get folderDueWeek => 'Fin de semaine';

  @override
  String get folderDuePick => 'Autre date…';

  @override
  String get folderPhoto => 'Première page';

  @override
  String folderPhotoHint(String head) {
    return 'Une photo aide le $head à reconnaître le dossier.';
  }

  @override
  String get folderPhotoAdd => 'Photographier';

  @override
  String get folderPhotoChange => 'Changer';

  @override
  String get folderPhotoRemove => 'Retirer';

  @override
  String get folderPhotoError => 'Cette image n\'a pas pu être lue.';

  @override
  String folderNote(String head) {
    return 'Note pour le $head';
  }

  @override
  String get folderNoteHint => 'Facultatif · ex. le partenaire signe demain';

  @override
  String get errFolderSubject => 'Indiquez l\'objet du parapheur';

  @override
  String get errFolderFrom => 'Choisissez la direction qui l\'envoie';

  @override
  String get foldersEmptyMinister => 'Aucun parapheur en attente';

  @override
  String get foldersEmptyHandBack => 'Rien à rendre';

  @override
  String get foldersEmptyDone => 'Aucun parapheur rendu';

  @override
  String get alertFolderVeryUrgent => 'Parapheur très urgent';

  @override
  String get alertFolderNew => 'Nouveau parapheur à signer';

  @override
  String alertFolderWanted(String head) {
    return 'Le $head demande un parapheur';
  }

  @override
  String get alertFolderSigned => 'Parapheur signé · à rendre';

  @override
  String get alertFolderReturned => 'Parapheur retourné · à rendre';

  @override
  String get alertFolderReady => 'Votre parapheur est signé';

  @override
  String get alertFolderBack => 'Votre parapheur est retourné';

  @override
  String alertFoldersUrgent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parapheurs urgents attendent votre signature',
      one: '1 parapheur urgent attend votre signature',
    );
    return '$_temp0';
  }

  @override
  String get auditFolderLogged => 'a enregistré un parapheur';

  @override
  String get auditFolderSigned => 'a signé un parapheur';

  @override
  String get auditFolderReturned => 'a retourné un parapheur';

  @override
  String get auditFolderWanted => 'a demandé un parapheur';

  @override
  String get auditFolderHandedBack => 'a rendu un parapheur';

  @override
  String get areaFolders => 'Parapheurs';

  @override
  String folderEvReceived(String name) {
    return 'Reçu par $name';
  }

  @override
  String folderEvWanted(String head) {
    return 'Demandé par le $head';
  }

  @override
  String folderEvBrought(String head) {
    return 'Apporté au $head';
  }

  @override
  String get folderEvSigned => 'Signé';

  @override
  String get folderEvReturned => 'Retourné';

  @override
  String get folderEvHandedBack => 'Rendu à la direction';

  @override
  String get folderNoteFrom => 'Note du secrétariat';

  @override
  String folderRemark(String head) {
    return 'Remarque du $head';
  }

  @override
  String get folderHistory => 'Parcours';

  @override
  String agoHours(int count) {
    return '$count h';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String get briefFactSign => 'À signer';

  @override
  String get briefFolders => 'Parapheurs à signer';

  @override
  String get reportFolders => 'Parapheurs reçus / signés';

  @override
  String get reportSignTime => 'Délai moyen de signature';

  @override
  String get reportOldFolders => 'Parapheurs en attente depuis plus de 3 jours';

  @override
  String get homeToSign => 'Parapheurs à signer';

  @override
  String briefSignCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parapheurs à signer',
      one: '1 parapheur à signer',
      zero: 'Aucun parapheur à signer',
    );
    return '$_temp0';
  }

  @override
  String briefSignVery(int count) {
    return 'dont $count très urgent';
  }

  @override
  String get briefNothingToSign => 'Aucun parapheur en attente.';

  @override
  String foldersWaitingDesk(String head, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parapheurs attendent la signature du $head',
      one: '1 parapheur attend la signature du $head',
      zero: 'Aucun parapheur chez le $head',
    );
    return '$_temp0';
  }

  @override
  String foldersEmptyDesk(String head) {
    return 'Aucun parapheur chez le $head';
  }

  @override
  String get navGroupToday => 'Aujourd\'hui';

  @override
  String get navGroupCabinet => 'Cabinet';

  @override
  String get navGroupFollow => 'Suivi';

  @override
  String get navGroupResources => 'Ressources';

  @override
  String get navGroupAdmin => 'Administration';

  @override
  String get navFoldersShort => 'À signer';

  @override
  String get navVisitorsShort => 'Attente';

  @override
  String navCountHint(int count) {
    return '$count en attente';
  }

  @override
  String get searchButton => 'Rechercher';

  @override
  String get searchGroupPages => 'Pages';

  @override
  String get searchGroupPeople => 'Personnes';

  @override
  String get searchGroupFolders => 'Parapheurs';

  @override
  String get searchGroupMeetings => 'Réunions';

  @override
  String get searchGroupInstructions => 'Instructions';

  @override
  String get searchGroupAudiences => 'Demandes';

  @override
  String get searchToDo => 'À traiter';

  @override
  String searchNoResult(String query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String get searchKeysChoose => 'choisir';

  @override
  String get searchKeysOpen => 'ouvrir';

  @override
  String get searchKeysClose => 'fermer';

  @override
  String get receivedNone => 'Personne pour l\'instant';

  @override
  String get expectedToday => 'Attendus aujourd\'hui';

  @override
  String get expectedNone => 'Plus de rendez-vous';

  @override
  String expectedIn(String time) {
    return 'dans $time';
  }

  @override
  String get roleSgSecretariat => 'Secrétariat du SG';

  @override
  String get officeMinister => 'Ministre';

  @override
  String get officeSg => 'Secrétaire général';

  @override
  String get officeSwitch => 'Bureau';

  @override
  String get visitorFor => 'Pour qui ?';

  @override
  String get requestWithWhom => 'Avec qui ?';

  @override
  String get requestWithMinister => 'Avec le Ministre';

  @override
  String get requestWithSg => 'Avec le Secrétaire général';

  @override
  String get sgAddress => 'Monsieur le Secrétaire général';

  @override
  String get folderVisa => 'Viser · au Ministre';

  @override
  String get folderVisaed => 'Visé par le SG';

  @override
  String get folderForwarded => 'Transmis au Ministre';

  @override
  String get alertFolderVisaed => 'Parapheur visé par le SG';

  @override
  String get auditFolderVisaed => 'a visé un parapheur';

  @override
  String get headMinister => 'Ministre';

  @override
  String get headSg => 'Secrétaire général';

  @override
  String foldersWaitingVisa(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parapheurs attendent votre visa',
      one: '1 parapheur attend votre visa',
      zero: 'Aucun parapheur à viser',
    );
    return '$_temp0';
  }

  @override
  String folderEvVisaed(String name) {
    return 'Visé par $name';
  }

  @override
  String get homeInAudience => 'En audience';

  @override
  String homeInAudienceSince(String time) {
    return 'Depuis $time';
  }

  @override
  String get homeNextVisitor => 'En attente';

  @override
  String homeNextIn(String time) {
    return 'Dans $time';
  }

  @override
  String get homeNextAppointment => 'Prochain rendez-vous';

  @override
  String get homeCalmTitle => 'Rien ne presse';

  @override
  String homeCalmNext(String what, String time) {
    return 'Prochain : $what à $time.';
  }

  @override
  String get homeCalmFree => 'Programme terminé';

  @override
  String get homeDecide => 'À décider';

  @override
  String get homeDecideNone => 'Tout est à jour';

  @override
  String homeDecideMore(int count) {
    return 'Voir les $count autres';
  }

  @override
  String get homeToday => 'Aujourd\'hui';

  @override
  String get homeTodayEmpty => 'Journée libre';

  @override
  String get homeReply => 'Répondre';

  @override
  String get homeKindFolder => 'Parapheur';

  @override
  String get homeKindAudience => 'Audience';

  @override
  String get homeKindMeetingRequest => 'Réunion demandée';

  @override
  String get homeKindInstruction => 'Instruction terminée';

  @override
  String get homeMeeting => 'Réunion';

  @override
  String get showLess => 'Voir moins';

  @override
  String get markRead => 'Marquer comme lu';

  @override
  String get settingsModules => 'Modules';

  @override
  String get settingsModulesHint =>
      'Un module désactivé disparaît partout ; ses données sont gardées.';

  @override
  String get moduleCore =>
      'Toujours actifs : agenda, salle d\'attente, convocations, annuaire, alertes et Mon espace.';

  @override
  String get packEssential => 'Essentiel';

  @override
  String get packCabinet => 'Cabinet';

  @override
  String get packFull => 'Complet';

  @override
  String get packCustom => 'Sur mesure';

  @override
  String get moduleAudiencesBody =>
      'Les collaborateurs demandent une audience ou une réunion.';

  @override
  String get moduleInstructionsBody => 'Instructions envoyées et leur suivi.';

  @override
  String get moduleMeetingsBody =>
      'Convoquer, suivre les réponses, noter les décisions.';

  @override
  String get moduleFoldersBody => 'Suivi des parapheurs papier à signer.';

  @override
  String get moduleBriefBody =>
      'Le point du matin et le rapport de la semaine.';

  @override
  String get moduleOrgansBody => 'Fiches des organismes sous tutelle.';

  @override
  String get moduleSgOffice => 'Bureau du SG';

  @override
  String get moduleSgOfficeBody =>
      'Agenda, visiteurs et parapheurs propres au SG.';

  @override
  String get navPerformance => 'Bilan';

  @override
  String get modulePerformanceBody =>
      'Les chiffres du cabinet : délais, attente, décisions.';

  @override
  String get perfSubtitle =>
      'Le travail du cabinet en chiffres, comparé à la période précédente.';

  @override
  String perfDays(Object count) {
    return '$count jours';
  }

  @override
  String get perfOnTime => 'À temps';

  @override
  String perfOnTimeSub(Object done, Object late) {
    return '$done terminées · $late en retard aujourd\'hui';
  }

  @override
  String get perfWait => 'Attente';

  @override
  String perfWaitSub(Object long, Object visitors) {
    return '$visitors visiteurs · $long ont attendu 30 min ou plus';
  }

  @override
  String get perfSummons => 'Réponse';

  @override
  String perfSummonsSub(Object count) {
    return '$count convocations';
  }

  @override
  String get perfRequests => 'Demandes';

  @override
  String perfRequestsSub(Object answered, Object time, Object total) {
    return '$answered sur $total · réponse en $time';
  }

  @override
  String perfRequestsSubNone(Object answered, Object total) {
    return '$answered sur $total';
  }

  @override
  String get perfSign => 'Signature';

  @override
  String perfSignSub(Object decided, Object received) {
    return '$received parapheurs reçus · $decided traités';
  }

  @override
  String get perfDecisions => 'Décisions';

  @override
  String perfDecisionsSub(Object done, Object total) {
    return '$done sur $total décisions de réunion';
  }

  @override
  String get perfNoData => 'Aucune donnée';

  @override
  String get perfBetter => 'Mieux qu\'avant';

  @override
  String get perfWorse => 'Moins bien qu\'avant';

  @override
  String get perfSame => 'Stable';

  @override
  String perfPoints(Object count, Object sign) {
    return '$sign$count pts';
  }

  @override
  String get perfWaitChart => 'Salle d\'attente, jour par jour';

  @override
  String get perfWaitChartHint => 'Attente moyenne avant d\'être reçu.';

  @override
  String perfWaitTip(Object day, Object visitors, Object wait) {
    return '$day · $visitors visiteurs · $wait';
  }

  @override
  String get perfNoVisitors => 'aucun visiteur';

  @override
  String get perfByDirectorate => 'Par direction';

  @override
  String perfLine(Object folders, Object given, Object late) {
    return '$given instructions · $late en retard · $folders parapheurs';
  }

  @override
  String perfLateBy(Object time) {
    return 'retard moyen $time';
  }

  @override
  String perfOnTimeShort(Object rate) {
    return '$rate % à temps';
  }

  @override
  String get perfTrial =>
      'Ces chiffres servent aussi de mesures pour l\'essai.';

  @override
  String daysHours(Object days, Object hours) {
    return '$days j $hours h';
  }

  @override
  String perfAverage(Object time) {
    return 'moyenne $time';
  }

  @override
  String get perfBetterShort => 'Mieux';

  @override
  String get perfWorseShort => 'Moins bien';

  @override
  String get moduleProtocol => 'Protocole';

  @override
  String get moduleProtocolBody =>
      'Date hégirienne, jours fériés et fêtes nationales, prière du vendredi, photo et délégation des VIP.';

  @override
  String get fridayPrayer => 'Prière du vendredi';

  @override
  String errPrayerClash(String end, String start) {
    return 'Ce créneau chevauche la prière du vendredi ($start – $end). Choisissez une autre heure.';
  }

  @override
  String holidayWarning(String name) {
    return 'Jour férié : $name. Vérifiez que le rendez-vous est voulu.';
  }

  @override
  String get protocolKindHoliday => 'Jour férié';

  @override
  String get protocolKindNational => 'Fête nationale';

  @override
  String get protocolKindObservance => 'Journée à marquer';

  @override
  String protocolNationalDay(String country) {
    return 'Fête nationale · $country';
  }

  @override
  String get briefProtocol => 'Calendrier protocolaire';

  @override
  String get briefProtocolHint =>
      'Les 7 prochains jours : pensez aux messages de félicitations.';

  @override
  String get protocolTomorrow => 'Demain';

  @override
  String protocolInDays(int count) {
    return 'Dans $count jours';
  }

  @override
  String get protocolCalendar => 'Calendrier protocolaire';

  @override
  String get protocolCalendarSubtitle =>
      'Jours fériés, fêtes nationales et journées que le ministère marque. Ils s\'affichent dans l\'agenda et le point du jour.';

  @override
  String get protocolAdd => 'Ajouter une date';

  @override
  String get protocolEdit => 'Modifier la date';

  @override
  String get protocolNameFr => 'Nom en français';

  @override
  String get protocolNameAr => 'Nom en arabe';

  @override
  String get protocolCountryFr => 'Pays en français';

  @override
  String get protocolCountryAr => 'Pays en arabe';

  @override
  String get protocolHijri => 'Calendrier hégirien';

  @override
  String get protocolGregorian => 'Calendrier grégorien';

  @override
  String get protocolMonth => 'Mois';

  @override
  String get protocolDay => 'Jour';

  @override
  String get errProtocolNameFr => 'Écrivez le nom en français';

  @override
  String get errProtocolNameAr => 'Écrivez le nom en arabe';

  @override
  String get protocolRestore => 'Revenir au calendrier d\'origine';

  @override
  String get protocolRestored => 'Calendrier d\'origine rétabli';

  @override
  String get protocolSaved => 'Calendrier enregistré';

  @override
  String get protocolDeleted => 'Date retirée du calendrier';

  @override
  String get protocolDelete => 'Retirer du calendrier';

  @override
  String get protocolSearch => 'Pays ou fête';

  @override
  String get protocolEmpty => 'Aucune date ne correspond';

  @override
  String protocolNextOn(String date) {
    return 'Prochaine fois : $date';
  }

  @override
  String get settingsProtocol => 'Protocole';

  @override
  String get settingsProtocolHint =>
      'La prière du vendredi reste libre dans tous les agendas.';

  @override
  String get prayerFrom => 'Début';

  @override
  String get prayerTo => 'Fin';

  @override
  String get hijriAdjust => 'Date hégirienne';

  @override
  String hijriAdjustHint(String date) {
    return 'Décalez d\'un jour si l\'annonce officielle du croissant diffère. Aujourd\'hui : $date';
  }

  @override
  String get delegation => 'Délégation';

  @override
  String get delegationHint =>
      'Les personnes qui accompagnent le visiteur, pour le protocole.';

  @override
  String get delegationAdd => 'Ajouter un membre';

  @override
  String get delegateName => 'Nom';

  @override
  String delegationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes l\'accompagnent',
      one: '1 personne l\'accompagne',
    );
    return '$_temp0';
  }

  @override
  String get visitorPhoto => 'Photo du visiteur';

  @override
  String get visitorPhotoTake => 'Prendre la photo';

  @override
  String get visitorPhotoRetake => 'Reprendre';

  @override
  String delegateRemove(String name) {
    return 'Retirer $name';
  }

  @override
  String get settingsUnsaved =>
      'Modifications non enregistrées : appuyez sur Enregistrer pour les appliquer sur tous les appareils.';

  @override
  String get wallShow => 'Afficher sur l\'écran d\'accueil';

  @override
  String get wallShowHint => 'Visible par tous dans le hall d\'entrée.';

  @override
  String wallTicket(int n) {
    return 'N° $n';
  }

  @override
  String visitorRegisteredTicket(int n) {
    return 'Visiteur enregistré · numéro $n, à lui indiquer.';
  }

  @override
  String get navWall => 'Écran d\'accueil';

  @override
  String get moduleWall => 'Écran d\'accueil';

  @override
  String get moduleWallBody =>
      'Programme public du jour et appel des visiteurs par numéro, sur l\'écran du hall.';

  @override
  String get wallProgramme => 'Programme du jour';

  @override
  String get wallCalling => 'Appel en cours';

  @override
  String get wallProceed => 'Veuillez vous présenter.';

  @override
  String get wallPatience =>
      'Merci de votre patience : vous serez appelé par votre numéro.';

  @override
  String get wallNext => 'En attente';

  @override
  String get wallNoProgramme => 'Aucun événement public aujourd\'hui.';

  @override
  String get wallWelcome => 'Bienvenue';

  @override
  String get wallExit => 'Quitter l\'écran d\'accueil';

  @override
  String get wallOfficeMinister => 'Bureau du Ministre';

  @override
  String get wallOfficeSg => 'Bureau du SG';

  @override
  String get wallNobodyWaiting => 'Personne en attente';

  @override
  String get visitorMoreDetails => 'Organisation et motif (facultatif)';

  @override
  String get mySpaceTabMe => 'Moi';

  @override
  String get mySpaceTabRequests => 'Demandes';

  @override
  String get mySpaceTabFollow => 'Suivi';

  @override
  String get perfTabFigures => 'Chiffres';

  @override
  String get perfTabWait => 'Attente';

  @override
  String get perfTabDirectorates => 'Directions';

  @override
  String get wallOpenAtStart => 'Ouvrir cet écran au démarrage de l\'appareil';

  @override
  String get wallOpenAtStartOn =>
      'Cet écran s\'ouvrira au démarrage de l\'appareil';

  @override
  String get wallOpenAtStartOff => 'Cet écran ne s\'ouvrira plus au démarrage';

  @override
  String get roleWallScreen => 'Écran d\'accueil';

  @override
  String get wallSignOut => 'Se déconnecter de l\'écran d\'accueil';

  @override
  String get wallSignOutTitle => 'Se déconnecter ?';

  @override
  String get wallSignOutBody => 'Cet écran reviendra à la page de connexion.';

  @override
  String get navCalls => 'Appels';

  @override
  String get moduleCallsBody =>
      'Appels vocaux entre les tablettes du cabinet, sur le réseau local, sans téléphone.';

  @override
  String get callAction => 'Appeler';

  @override
  String get callIncoming => 'Appel entrant';

  @override
  String get callDialing => 'Appel en cours…';

  @override
  String get callConnecting => 'Connexion…';

  @override
  String get callAnswer => 'Répondre';

  @override
  String get callDecline => 'Refuser';

  @override
  String get callHangUp => 'Raccrocher';

  @override
  String get callKeypad => 'Clavier';

  @override
  String get callKeypadHint => 'Poste ou nom';

  @override
  String get callKeypadNone => 'Aucun poste à ce numéro';

  @override
  String get callMute => 'Couper le micro';

  @override
  String get callSpeaker => 'Haut-parleur';

  @override
  String get callMinimize => 'Réduire';

  @override
  String get callOpen => 'Revenir à l\'appel';

  @override
  String get callEnded => 'Appel terminé';

  @override
  String get callDeclined => 'Appel refusé';

  @override
  String get callNoAnswer => 'Pas de réponse';

  @override
  String get callBusy => 'Occupé : déjà en ligne';

  @override
  String get callCancelled => 'Appel annulé';

  @override
  String callMissedFrom(String name) {
    return 'Appel manqué de $name';
  }

  @override
  String get callDeskMinister => 'Secrétariat du Ministre';

  @override
  String get callDeskSg => 'Secrétariat du SG';

  @override
  String get callsSubtitle => 'Le cabinet en un geste, sans téléphone.';

  @override
  String get callsQuick => 'Appel rapide';

  @override
  String get callsRecent => 'Récents';

  @override
  String get callsEmpty => 'Aucun appel récent';

  @override
  String get callBack => 'Rappeler';

  @override
  String get callOutgoing => 'Sortant';

  @override
  String get callIncomingShort => 'Entrant';

  @override
  String get callMissedShort => 'Manqué';

  @override
  String get callsHint =>
      'Pour appeler quelqu\'un d\'autre, ouvrez sa fiche dans l\'annuaire.';

  @override
  String get sidebarCollapse => 'Replier le menu';

  @override
  String get sidebarExpand => 'Déplier le menu';

  @override
  String get officeSgShort => 'SG';

  @override
  String get agendaViewList => 'Liste';

  @override
  String get agendaView => 'Affichage';

  @override
  String get agendaViewDay => 'Jour';

  @override
  String get agendaViewWeek => 'Semaine';

  @override
  String agendaFree(String duration) {
    return 'Libre · $duration';
  }

  @override
  String get agendaPreviousMonth => 'Mois précédent';

  @override
  String get agendaNextMonth => 'Mois suivant';

  @override
  String get previousDay => 'Jour précédent';

  @override
  String get nextDay => 'Jour suivant';

  @override
  String get settingsUnsavedShort => 'Modifications non enregistrées';

  @override
  String get navAccountsShort => 'Comptes';

  @override
  String get loadError =>
      'Impossible de charger\nVérifiez la connexion, puis réessayez.';

  @override
  String get retry => 'Réessayer';

  @override
  String get navNow => 'En cours';

  @override
  String get navDecide => 'À décider';

  @override
  String get navShowAll => 'Tout afficher';

  @override
  String get navSimpleMode => 'Mode simple';

  @override
  String get navShowAllHint => 'Toutes les pages';

  @override
  String get navSimpleHint => 'Revenir à l\'essentiel';

  @override
  String get decideSubtitle =>
      'Tout ce qui attend votre décision, le plus urgent d\'abord.';

  @override
  String get delegateToDesk => 'Confier au secrétariat';

  @override
  String get delegateNoteHint => 'Un mot pour le secrétariat (facultatif)';

  @override
  String get delegateDone => 'Confié au secrétariat';

  @override
  String noticeDelegated(String head, String title) {
    return 'Le $head vous confie : $title';
  }

  @override
  String appointmentSaveFailed(String code) {
    return 'Le rendez-vous n\'a pas été enregistré : le serveur l\'a refusé ($code). Vérifiez la connexion ; si cela continue, les règles Firebase sont peut-être à recoller.';
  }

  @override
  String noticeAgendaAdded(String name, String when) {
    return 'Nouveau rendez-vous dans votre agenda : $name, $when.';
  }

  @override
  String noticeAgendaMoved(String name, String from, String to) {
    return 'Rendez-vous avec $name déplacé du $from au $to.';
  }

  @override
  String noticeAgendaCancelled(String name, String from) {
    return 'Rendez-vous avec $name du $from annulé.';
  }

  @override
  String get lookTitle => 'Apparence';

  @override
  String get lookAuto => 'Auto';

  @override
  String get lookLight => 'Clair';

  @override
  String get lookNight => 'Sombre';

  @override
  String get lookDevice => 'Appareil';

  @override
  String get lookAutoHint => 'Clair le jour, sombre de 19 h à 7 h.';

  @override
  String get lookDeviceHint => 'Suit le mode sombre de l’appareil.';

  @override
  String get lookLightHint => 'Toujours clair.';

  @override
  String get lookNightHint =>
      'Toujours sombre, plus doux pour les yeux le soir.';

  @override
  String get loginTitle => 'Connexion';

  @override
  String get loginShowcaseTitle => 'Le cabinet, en un coup d\'œil.';

  @override
  String get loginShowcaseBody =>
      'Agenda, visiteurs, parapheurs et appels : tout ce qui compte pour le Ministre, au bon moment.';

  @override
  String get loginSecure =>
      'Connexion chiffrée · réservée au personnel du cabinet';

  @override
  String get showPassword => 'Afficher le mot de passe';

  @override
  String get hidePassword => 'Masquer le mot de passe';

  @override
  String get loginSampleKicker => 'Prochain à entrer · 12 min';

  @override
  String get loginSampleTime => '09:00 · Conseil de cabinet';

  @override
  String get loginSampleSign => '3 parapheurs à signer';

  @override
  String get callLive => 'En communication';

  @override
  String callFrom(String name) {
    return '$name vous appelle';
  }

  @override
  String callTo(String name) {
    return 'Vous appelez $name';
  }

  @override
  String callLiveWith(String name) {
    return 'En communication avec $name';
  }

  @override
  String get agendaViewMonth => 'Mois';

  @override
  String get previousMonth => 'Mois précédent';

  @override
  String get nextMonth => 'Mois suivant';

  @override
  String agendaConflict(String name, String time) {
    return 'Ce créneau chevauche $name ($time).';
  }

  @override
  String appointmentMovedTo(String time) {
    return 'Rendez-vous déplacé à $time.';
  }

  @override
  String get agendaFilter => 'Filtrer par catégorie';

  @override
  String get agendaFilterAll => 'Tout afficher';

  @override
  String appointmentSoon(int minutes) {
    return 'Rendez-vous dans $minutes min';
  }

  @override
  String get daySheetTitle => 'Programme du jour';

  @override
  String get daySheetPrint => 'Imprimer la journée';

  @override
  String get daySheetFile => 'programme';

  @override
  String get daySheetColTime => 'Heure';

  @override
  String get daySheetColSeen => 'Reçu';

  @override
  String get repeatLabel => 'Répéter';

  @override
  String get repeatNone => 'Une fois';

  @override
  String get repeatDaily => 'Chaque jour ouvré';

  @override
  String get repeatWeekly => 'Chaque semaine';

  @override
  String repeatTimes(int n) {
    return '$n fois';
  }

  @override
  String repeatCreated(int n) {
    return '$n rendez-vous créés.';
  }

  @override
  String appointmentResized(String duration) {
    return 'Durée changée : $duration.';
  }

  @override
  String get seriesCancelAll => 'Toute la série';

  @override
  String get seriesCancelOne => 'Celui-ci seulement';

  @override
  String seriesCancelled(int n) {
    return '$n rendez-vous annulés';
  }

  @override
  String get seriesApplyAll => 'Appliquer aux suivants de la série';

  @override
  String get seriesApplyAllHint =>
      'Nom, objet, lieu, catégorie et durée ; l\'heure de chacun ne change pas.';

  @override
  String get seriesBadge => 'Série';

  @override
  String get forgotPassword => 'Mot de passe oublié ?';

  @override
  String resetSent(String email) {
    return 'Si un compte existe pour $email, un lien pour choisir un nouveau mot de passe vient d\'y être envoyé.';
  }

  @override
  String get resetNeedsEmail =>
      'Saisissez d\'abord votre e-mail, puis touchez « Mot de passe oublié ? ».';

  @override
  String get tooManyTries => 'Trop d\'essais. Réessayez dans quelques minutes.';

  @override
  String get adminHomeSubtitle =>
      'L\'état du système et du cabinet aujourd\'hui.';

  @override
  String get adminActiveAccounts => 'Comptes';

  @override
  String adminPendingCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tablettes en attente de code',
      one: '1 tablette en attente de code',
      zero: 'Tous activés',
    );
    return '$_temp0';
  }

  @override
  String get adminDevicesOnline => 'En ligne';

  @override
  String get adminAllOnline => 'Tous en ligne';

  @override
  String adminOneOffline(String name) {
    return '$name hors ligne';
  }

  @override
  String get adminModulesOn => 'Modules';

  @override
  String get adminAllModules => 'Tous activés';

  @override
  String adminModulesOffCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count désactivés',
      one: '1 désactivé',
    );
    return '$_temp0';
  }

  @override
  String get adminLastBackup => 'Sauvegarde';

  @override
  String get adminBackupToday => 'Aujourd\'hui, réussie';

  @override
  String get adminBackupNone => 'Avec le serveur du ministère';

  @override
  String adminOffline(int count) {
    return '$count hors ligne';
  }

  @override
  String adminOneModuleOff(String name) {
    return '$name désactivé';
  }

  @override
  String get adminRecentActivity => 'Activité récente';

  @override
  String get adminFullJournal => 'Journal complet';

  @override
  String get adminCreateAccount => 'Créer un compte';

  @override
  String get moreActions => 'Plus d\'actions';

  @override
  String get roleCabinetDirector => 'Directeur de Cabinet';

  @override
  String get auditAppointmentRestored => 'a rétabli un rendez-vous';

  @override
  String get auditSpeechAdded => 'a ajouté un discours';

  @override
  String get auditSpeechRemoved => 'a retiré un discours';

  @override
  String get auditDecisionRemoved => 'a retiré une décision';

  @override
  String get auditFolderEdited => 'a modifié un parapheur';

  @override
  String get auditFolderReopened => 'a remis un parapheur à signer';

  @override
  String get auditFolderBrought => 'a apporté un parapheur';

  @override
  String get auditPermissionsChanged => 'a changé des autorisations';

  @override
  String get auditSecretChanged => 'a changé son code ou son mot de passe';

  @override
  String get auditSecretReset => 'a donné un nouveau code ou mot de passe';

  @override
  String get auditEnrolmentCodeCreated => 'a créé un code de tablette';

  @override
  String get auditDeviceEnrolled => 'a activé une tablette';

  @override
  String get auditDeviceRemoved => 'a retiré une tablette';

  @override
  String get categoryDetailLabel => 'Précisez la catégorie';

  @override
  String get categoryDetailHint => 'Exemple : entrepreneur, voisin…';

  @override
  String get resetAskAdmin =>
      'Demandez un nouveau mot de passe au super-administrateur.';

  @override
  String get refusedStale =>
      'Quelqu\'un vient de modifier cet élément. Voici la version à jour, réessayez.';

  @override
  String get refusedState =>
      'Cette action n\'est plus possible : l\'élément a changé.';

  @override
  String get refusedRights => 'Votre compte ne permet pas cette action.';

  @override
  String get refusedOther =>
      'Le serveur a refusé cette action. Rien n\'a été enregistré.';

  @override
  String get certificateError =>
      'Le certificat de ce serveur n\'est pas reconnu. Prévenez l\'informatique.';

  @override
  String get serverAddress => 'Adresse du serveur';

  @override
  String get serverAddressHelp =>
      'Donnée par l\'informatique du ministère. Vide : la démonstration en ligne.';

  @override
  String get serverAddressHint => 'secretariat.culture.lan';

  @override
  String get serverNotFound =>
      'Aucun serveur Smart Secretariat à cette adresse.';

  @override
  String get serverNotPrivate =>
      'Une adresse hors du réseau du ministère doit commencer par https.';

  @override
  String get serverUnencrypted =>
      'Connexion non chiffrée : pour les essais seulement.';

  @override
  String get serverConnect => 'Se connecter à ce serveur';

  @override
  String get newEnrolmentCode => 'Nouveau code de tablette';

  @override
  String get newPassword => 'Nouveau mot de passe';

  @override
  String get newPin => 'Nouveau code PIN';

  @override
  String get secretReset => 'Nouveau code enregistré. Donnez-le à la personne.';

  @override
  String get weakPin => 'Code trop simple. Évitez 1234 ou 0000.';

  @override
  String get signInWithEmail => 'Se connecter avec un e-mail';

  @override
  String get signInWithCode => 'Utiliser un code de tablette';

  @override
  String get accountKeys => 'Codes et mot de passe';

  @override
  String get urgentPill => 'Urgent';

  @override
  String get kindVisit => 'Visite';

  @override
  String get kindMission => 'Mission';

  @override
  String get kindProtocol => 'Protocole';

  @override
  String get kindCeremony => 'Cérémonie';

  @override
  String get kindOutsideMeeting => 'Réunion extérieure';

  @override
  String get kindMeeting => 'Réunion';

  @override
  String get kindLabel => 'Type d\'événement';

  @override
  String get eventNew => 'Nouvel événement';

  @override
  String get eventEdit => 'Modifier l\'événement';

  @override
  String get eventTitleLabel => 'Titre de l\'événement';

  @override
  String get errEventTitle => 'Indiquez le titre de l\'événement';

  @override
  String get eventNotesLabel => 'Notes pour le cabinet (cortège, tenue…)';

  @override
  String get eventNotes => 'Notes';

  @override
  String get speechWanted => 'Discours attendu';

  @override
  String get speechWantedHint =>
      'Le rédacteur est prévenu, et le discours manquant est signalé.';

  @override
  String get moduleSpeeches => 'Discours';

  @override
  String get navSpeeches => 'Discours';

  @override
  String speechesSubtitle(String head) {
    return 'Les prochains discours du $head, prêts ou attendus';
  }

  @override
  String get speechesToCome => 'À préparer';

  @override
  String get speechesReady => 'Prêts';

  @override
  String get speechesNone => 'Aucun discours attendu';

  @override
  String get speechReady => 'Prêt';

  @override
  String speechVersion(int n) {
    return 'Version $n';
  }

  @override
  String get speechMissing => 'Discours manquant';

  @override
  String get speechRead => 'Lire le discours';

  @override
  String get speechSend => 'Déposer le discours';

  @override
  String get speechSendVersion => 'Déposer une nouvelle version';

  @override
  String speechBy(String name, String when) {
    return '$name, $when';
  }

  @override
  String get speechVersions => 'Versions';

  @override
  String get speechCurrent => 'Version actuelle';

  @override
  String get speechRemove => 'Retirer cette version';

  @override
  String speechRemoveConfirm(String name) {
    return 'Retirer « $name » ? La version précédente redevient la version actuelle.';
  }

  @override
  String get speechRemoved => 'Version retirée';

  @override
  String get speechNotPdf => 'Choisissez un fichier PDF.';

  @override
  String speechTooLarge(String max) {
    return 'Ce fichier est trop lourd ($max au plus).';
  }

  @override
  String get speechSent => 'Discours déposé. Le cabinet est prévenu.';

  @override
  String get speechSending => 'Envoi du discours…';

  @override
  String get speechPick => 'Choisir le PDF';

  @override
  String speechPickHint(String max) {
    return 'Un fichier PDF, $max au plus';
  }

  @override
  String get speechOpenFailed => 'Ce discours n\'a pas pu être ouvert.';

  @override
  String speechPage(int n, int total) {
    return 'Page $n sur $total';
  }

  @override
  String get speechPrint => 'Imprimer';

  @override
  String megabytes(String n) {
    return '$n Mo';
  }

  @override
  String kilobytes(int n) {
    return '$n Ko';
  }

  @override
  String programmeOf(String head) {
    return 'Programme du $head';
  }

  @override
  String get programmeAdd => 'Ajouter un événement';

  @override
  String get programmeBusy => 'Occupé';

  @override
  String get programmeEmpty => 'Rien de prévu';

  @override
  String get voiceInstruction => 'Instruction vocale';

  @override
  String get voiceInstructionHint => 'Appuyez, parlez, envoyez.';

  @override
  String get voiceStart => 'Dicter l\'instruction';

  @override
  String get voiceStartHint =>
      'Touchez, parlez, touchez encore. Trois minutes au plus.';

  @override
  String get voiceStop => 'Arrêter';

  @override
  String get clearDate => 'Effacer la date';

  @override
  String get searchPeople => 'Rechercher une personne';

  @override
  String get voiceDiscard => 'Effacer l\'enregistrement';

  @override
  String get voiceRefused =>
      'Le micro n\'est pas autorisé. Autorisez-le dans les réglages de l\'appareil.';

  @override
  String get voiceListen => 'Écouter';

  @override
  String get voicePause => 'Pause';

  @override
  String get voiceFailed => 'Enregistrement illisible. Touchez pour réessayer.';

  @override
  String get voiceAdd => 'Ajouter un enregistrement';

  @override
  String voiceNumber(int n) {
    return 'Enregistrement $n';
  }

  @override
  String get voiceDeleted => 'Enregistrement effacé.';

  @override
  String voiceMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres enregistrements',
      one: '1 autre enregistrement',
    );
    return '$_temp0';
  }

  @override
  String get instructionTitleOptional => 'Instruction écrite (facultatif)';

  @override
  String get bringIn => 'Faire venir';

  @override
  String get bringInHint => 'Appeler tout de suite';

  @override
  String bringInPerson(String name) {
    return 'Faire venir : $name';
  }

  @override
  String get bringInCancel => 'Annuler l\'appel';

  @override
  String get bringInDesk => 'Secrétariat';

  @override
  String reminderIn(int n) {
    return 'Dans $n min';
  }

  @override
  String get reminderNow => 'C\'est l\'heure';

  @override
  String reminderUntil(String time) {
    return '$time · début dans';
  }

  @override
  String get reminderOk => 'Compris';

  @override
  String get reminderSnooze => 'Rappeler dans 5 min';

  @override
  String noticeSpeechAdded(String event, String when) {
    return 'Discours déposé pour « $event », $when';
  }

  @override
  String noticeSpeechMissing(String event, String when) {
    return 'Le discours de « $event » n\'est pas arrivé, $when';
  }

  @override
  String get soundsTitle => 'Sons des alertes';

  @override
  String get soundsSubtitle =>
      'Un son pour chaque type d\'alerte. Ce choix vous suit sur tous vos appareils.';

  @override
  String soundsOf(String alert) {
    return 'Son : $alert';
  }

  @override
  String get soundTry => 'Essayer';

  @override
  String get alertVip => 'Diplomates et VIP';

  @override
  String get alertUrgent => 'Tout ce qui est urgent';

  @override
  String get alertMeeting => 'Rappel de réunion';

  @override
  String get alertProtocol => 'Missions et protocole';

  @override
  String get alertSummons => 'Faire venir et convocations';

  @override
  String get alertCall => 'Appels';

  @override
  String get alertFolder => 'Parapheurs';

  @override
  String get alertUpdate => 'Autres nouvelles';

  @override
  String get soundSoft => 'Doux';

  @override
  String get soundCrystal => 'Cristal';

  @override
  String get soundMarimba => 'Marimba';

  @override
  String get soundCarillon => 'Carillon';

  @override
  String get soundStrings => 'Cordes';

  @override
  String get soundCall => 'Sonnerie';

  @override
  String get soundUrgent => 'Pressant';

  @override
  String get soundSilent => 'Silencieux';

  @override
  String get grantsTitle => 'Droits';

  @override
  String grantsFor(String name) {
    return 'Ce que $name peut faire en plus de sa fonction';
  }

  @override
  String get grantProtocol => 'Missions et protocole';

  @override
  String get grantProtocolHint =>
      'Ajoute des événements au programme. Voit les autres rendez-vous comme « Occupé ».';

  @override
  String get grantSpeeches => 'Discours';

  @override
  String get grantSpeechesHint =>
      'Dépose et lit les discours. Ne voit que les événements qui en demandent un.';

  @override
  String get grantsSaved => 'Autorisations enregistrées';

  @override
  String get attachedSg => 'Travaille auprès du SG';

  @override
  String get attachedSgHint => 'Le SG peut le faire venir en un geste.';

  @override
  String get moduleSpeechesBody =>
      'Les discours en PDF, attachés aux événements du programme.';

  @override
  String get bringInShort => 'Appeler';

  @override
  String programmeBusyAt(String range) {
    return 'Occupé, $range';
  }

  @override
  String agendaConflictBusy(String time) {
    return 'Ce créneau est déjà pris ($time).';
  }

  @override
  String homeVisitors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'visiteurs',
      one: 'visiteur',
    );
    return '$_temp0';
  }

  @override
  String homeUrgentOf(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dont $count urgents',
      one: 'dont 1 urgent',
      zero: 'aucun urgent',
    );
    return '$_temp0';
  }

  @override
  String homeDoneOf(int total) {
    return 'sur $total faites';
  }

  @override
  String homeInsDetail(int late, int validate) {
    return '$late en retard · $validate à valider';
  }

  @override
  String get homeDueWeek => 'Échéances de la semaine';

  @override
  String homeAppointments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rendez-vous',
      one: '1 rendez-vous',
      zero: 'Agenda',
    );
    return '$_temp0';
  }

  @override
  String get postToConfirm => 'À confirmer';

  @override
  String postsToConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count postes à confirmer',
      one: '1 poste à confirmer',
    );
    return '$_temp0';
  }

  @override
  String get servicesTitle => 'Services';

  @override
  String get postLabel => 'Poste officiel';

  @override
  String get speechTitle => 'Discours';

  @override
  String get removeContact => 'Retirer ce contact';

  @override
  String get agendaViewYear => 'Année';

  @override
  String get previousYear => 'Année précédente';

  @override
  String get nextYear => 'Année suivante';

  @override
  String get bigScreen => 'Grand écran';

  @override
  String get bigScreenHint => 'Des boîtes que vous placez vous-même';

  @override
  String get bigScreenLeave => 'Accueil habituel';

  @override
  String get bigScreenLeaveHint => 'Avec le menu sur le côté';

  @override
  String get boardEdit => 'Modifier';

  @override
  String get boardEditTitle => 'Modifier l\'écran';

  @override
  String get boardEditHint =>
      'Glissez une boîte pour la déplacer. Tirez son coin pour changer sa taille.';

  @override
  String get boardDone => 'Terminé';

  @override
  String get boardAdd => 'Ajouter';

  @override
  String get boardAddTitle => 'Ajouter une boîte';

  @override
  String get boardShown => 'Affichée';

  @override
  String get boardUndo => 'Revenir en arrière';

  @override
  String get boardReset => 'Disposition d\'origine';

  @override
  String get boardMore => 'Autres actions';

  @override
  String get boardPages => 'Toutes les pages';

  @override
  String boardMenu(String name) {
    return 'Options de la boîte $name';
  }

  @override
  String get boardHide => 'Retirer de l\'écran';

  @override
  String boardHideNamed(String name) {
    return 'Retirer $name';
  }

  @override
  String boardResize(String name) {
    return 'Changer la taille de $name';
  }

  @override
  String get boardSmall => 'Petite';

  @override
  String get boardMedium => 'Moyenne';

  @override
  String get boardLarge => 'Grande';

  @override
  String get boardLeft => 'Déplacer à gauche';

  @override
  String get boardRight => 'Déplacer à droite';

  @override
  String get boardUp => 'Monter';

  @override
  String get boardDown => 'Descendre';

  @override
  String get boardEmpty => 'L\'écran est vide. Ajoutez une première boîte.';

  @override
  String boardOpen(String name) {
    return 'Ouvrir $name';
  }

  @override
  String get boxNow => 'En cours';

  @override
  String get boxNowAbout =>
      'La personne reçue, le prochain visiteur ou le prochain rendez-vous';

  @override
  String get boxDecideAbout => 'Ce qui attend votre signature ou votre réponse';

  @override
  String get boxToday => 'Programme du jour';

  @override
  String get boxTodayAbout => 'Les rendez-vous et réunions d\'aujourd\'hui';

  @override
  String get boxWaitingAbout => 'Qui attend, et depuis quand';

  @override
  String get boxWaitingNone => 'Personne n\'attend';

  @override
  String get boxPeopleAbout => 'Appeler un collaborateur dans votre bureau';

  @override
  String get boxVoiceAbout => 'Dicter une instruction à voix haute';

  @override
  String get boxClock => 'Horloge';

  @override
  String get boxClockAbout => 'L\'heure et la date, lisibles de loin';

  @override
  String get boxNext => 'Jours à venir';

  @override
  String get boxNextAbout => 'Ce qui vous attend après aujourd\'hui';

  @override
  String get boxNextNone => 'Rien de prévu';

  @override
  String get boxMonth => 'Mois';

  @override
  String get boxMonthAbout => 'Le calendrier du mois, avec les jours chargés';

  @override
  String get boxInstructions => 'Instructions en cours';

  @override
  String get boxInstructionsAbout =>
      'Où en sont vos instructions, les retards d\'abord';

  @override
  String get boxInstructionsNone => 'Aucune instruction en cours';

  @override
  String devicesOfTotal(int online, int total) {
    return '$online sur $total';
  }

  @override
  String get accountYou => 'Vous';

  @override
  String get copyCode => 'Copier le code';

  @override
  String get codeCopied => 'Code copié';

  @override
  String get priorityHint => '5 passe en premier dans la salle d’attente.';

  @override
  String get needsDetailLabel => 'Préciser à la main';

  @override
  String get needsDetailHint =>
      'L’accueil écrit qui est le visiteur, comme pour « Autre ».';

  @override
  String get folderDetailTitle => 'Parapheur';

  @override
  String get audienceDetailTitle => 'Audience';

  @override
  String get instructionDetailTitle => 'Instruction';

  @override
  String get wishedTimes => 'Moments souhaités';

  @override
  String get errVoice => 'Enregistrez l\'instruction, ou écrivez-la.';

  @override
  String get errInstruction => 'Écrivez l\'instruction.';

  @override
  String get errRecipients => 'Choisissez au moins une personne.';

  @override
  String get personHideHint =>
      'Masquée, la personne disparaît de l\'annuaire ; rien n\'est supprimé.';

  @override
  String get spokenName => 'Commande vocale';

  @override
  String get moduleSpoken => 'Commande vocale';

  @override
  String get moduleSpokenBody =>
      'Le Ministre et le SG donnent leurs ordres en parlant, en français.';

  @override
  String get spokenOpen => 'Parler';

  @override
  String get spokenAsk => 'Que voulez-vous faire ?';

  @override
  String get spokenListening => 'Je vous écoute';

  @override
  String get spokenHint => 'Dites par exemple';

  @override
  String get spokenTyped => 'Écrivez votre demande';

  @override
  String get spokenStop => 'J\'ai fini de parler';

  @override
  String get spokenAgain => 'Parler encore';

  @override
  String get spokenConfirm => 'Confirmer';

  @override
  String get spokenNow => 'Maintenant';

  @override
  String spokenIn(int n) {
    return 'Dans $n s';
  }

  @override
  String get spokenCheck => 'C\'est bien cela ?';

  @override
  String get spokenWhich => 'Lequel ?';

  @override
  String spokenHeard(String text) {
    return '« $text »';
  }

  @override
  String get spokenUnknown => 'Je n\'ai pas compris';

  @override
  String get spokenUnknownHint => 'Essayez une de ces phrases.';

  @override
  String get spokenAll => 'Tout ce que vous pouvez dire';

  @override
  String get spokenRefused => 'Le micro n\'est pas autorisé';

  @override
  String get spokenRefusedHint =>
      'Autorisez-le dans les réglages, ou écrivez votre demande.';

  @override
  String get spokenOffline => 'La voix n\'est pas disponible';

  @override
  String get spokenOfflineHint =>
      'Il faut une connexion internet. Vous pouvez écrire votre demande.';

  @override
  String get spokenSilence => 'Je n\'ai rien entendu';

  @override
  String get spokenSilenceHint => 'Touchez le micro et parlez plus près.';

  @override
  String get spokenNone => 'La voix n\'existe pas sur ce navigateur';

  @override
  String get spokenNoneHint => 'Utilisez Chrome, ou écrivez votre demande.';

  @override
  String get spokenOff => 'Cette fonction n\'est pas activée';

  @override
  String get spokenCall => 'Appeler';

  @override
  String get spokenSummon => 'Faire venir';

  @override
  String get spokenSummonUrgent => 'Faire venir, urgent';

  @override
  String get spokenSummonNow => 'Faire venir tout de suite';

  @override
  String get spokenWithdraw => 'Annuler la convocation';

  @override
  String get spokenAdmit => 'Faire entrer';

  @override
  String get spokenFinish => 'Terminer la visite';

  @override
  String get spokenAvailable => 'Vous serez disponible';

  @override
  String get spokenUnavailable => 'Vous serez indisponible';

  @override
  String get spokenAvailableHint => 'Le secrétariat fait entrer les visiteurs.';

  @override
  String get spokenUnavailableHint =>
      'Seules les arrivées VIP et diplomates vous seront signalées.';

  @override
  String get spokenAdd => 'Nouveau rendez-vous';

  @override
  String get spokenMove => 'Déplacer le rendez-vous';

  @override
  String get spokenCancel => 'Annuler le rendez-vous';

  @override
  String get spokenDecline => 'Refuser la demande';

  @override
  String get spokenAccept => 'Accepter la demande';

  @override
  String get spokenInstruct => 'Nouvelle instruction';

  @override
  String get spokenBring => 'Demander le dossier';

  @override
  String spokenFrom(String when) {
    return 'Au lieu de $when';
  }

  @override
  String get spokenPickTime => 'Choisir l\'heure';

  @override
  String spokenDue(String when) {
    return 'Pour $when';
  }

  @override
  String spokenDoneSummon(String name) {
    return '$name est prévenu';
  }

  @override
  String spokenDoneAdmit(String name) {
    return 'Le secrétariat fait entrer $name';
  }

  @override
  String get spokenDoneFinish => 'Visite terminée';

  @override
  String get spokenDoneWithdraw => 'Convocation annulée';

  @override
  String get spokenDoneAdd => 'Rendez-vous ajouté';

  @override
  String get spokenDoneMove => 'Rendez-vous déplacé';

  @override
  String get spokenDoneCancel => 'Rendez-vous annulé';

  @override
  String get spokenDoneDecline => 'Demande refusée';

  @override
  String get spokenDoneInstruct => 'Instruction envoyée';

  @override
  String get spokenDoneBring => 'Le secrétariat apporte le dossier';

  @override
  String get spokenDoneAvailable => 'Vous êtes disponible';

  @override
  String get spokenDoneUnavailable => 'Vous êtes indisponible';

  @override
  String get spokenNoPerson => 'Je ne trouve pas cette personne';

  @override
  String get spokenNoWaiting => 'Personne n\'attend';

  @override
  String get spokenNoVisit => 'Aucune visite en cours';

  @override
  String get spokenNoAppointment => 'Je ne trouve pas ce rendez-vous';

  @override
  String get spokenNoRequest => 'Aucune demande à ce nom';

  @override
  String get spokenNoFolder => 'Je ne trouve pas ce dossier';

  @override
  String get spokenNoSummon => 'Aucune convocation en cours';

  @override
  String get spokenNoTime => 'À quelle heure ?';

  @override
  String get spokenNoWhat => 'Que faut-il lui dire ?';

  @override
  String get spokenNoTimeHint => 'Dites aussi la nouvelle heure.';

  @override
  String get spokenNoWhatHint => 'Dites le nom, puis ce qu\'il faut faire.';

  @override
  String get spokenNoHint => 'Vérifiez le nom et réessayez.';

  @override
  String spokenCannotSummon(String name) {
    return '$name ne peut pas être convoqué';
  }

  @override
  String get spokenClash => 'C\'est l\'heure de la prière du vendredi';

  @override
  String spokenWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes attendent',
      one: '1 personne attend',
      zero: 'Personne n\'attend',
    );
    return '$_temp0';
  }

  @override
  String get spokenNext => 'Prochain rendez-vous';

  @override
  String get spokenNextNone => 'Plus de rendez-vous prévu';

  @override
  String get spokenDayNone => 'Rien de prévu';

  @override
  String spokenSign(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dossiers à signer',
      one: '1 dossier à signer',
      zero: 'Rien à signer',
    );
    return '$_temp0';
  }

  @override
  String spokenTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instructions en cours',
      one: '1 instruction en cours',
      zero: 'Aucune instruction en cours',
    );
    return '$_temp0';
  }

  @override
  String spokenLeft(String time) {
    return 'dans $time';
  }

  @override
  String get spokenSee => 'Ouvrir';

  @override
  String spokenMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'et $count autres',
      one: 'et 1 autre',
    );
    return '$_temp0';
  }

  @override
  String get spokenPeople => 'Personnes et visiteurs';

  @override
  String get spokenAgenda => 'Agenda';

  @override
  String get spokenWork => 'Travail';

  @override
  String get spokenMoveAround => 'Se déplacer';
}

package mr.smartsecretariat.admin;

/** What the audit log can say, and the area it belongs to. */
public enum AuditAction {
  appointmentSaved(Area.agenda),
  appointmentMoved(Area.agenda),
  appointmentCancelled(Area.agenda),
  appointmentRestored(Area.agenda),
  visitorRegistered(Area.reception),
  visitorAdmitted(Area.reception),
  queueReordered(Area.reception),
  speechAdded(Area.agenda),
  speechRemoved(Area.agenda),
  summonSent(Area.summons),
  summonWithdrawn(Area.summons),
  audienceRequested(Area.audiences),
  audienceAccepted(Area.audiences),
  audienceProposed(Area.audiences),
  audienceDeclined(Area.audiences),
  instructionSent(Area.instructions),
  instructionValidated(Area.instructions),
  instructionSentBack(Area.instructions),
  instructionWithdrawn(Area.instructions),
  meetingConvened(Area.meetings),
  meetingEdited(Area.meetings),
  meetingCancelled(Area.meetings),
  meetingClosed(Area.meetings),
  decisionRecorded(Area.meetings),
  decisionRemoved(Area.meetings),
  meetingRequested(Area.meetings),
  folderLogged(Area.folders),
  folderEdited(Area.folders),
  folderSigned(Area.folders),
  folderVisaed(Area.folders),
  folderReturned(Area.folders),
  folderReopened(Area.folders),
  folderWanted(Area.folders),
  folderBrought(Area.folders),
  folderHandedBack(Area.folders),
  personSaved(Area.directory),
  personArchived(Area.directory),
  organSaved(Area.directory),
  photoApproved(Area.directory),
  photoRejected(Area.directory),
  accountCreated(Area.accounts),
  roleChanged(Area.accounts),
  permissionsChanged(Area.accounts),
  accountRevoked(Area.accounts),
  secretChanged(Area.accounts),
  secretReset(Area.accounts),
  enrolmentCodeCreated(Area.accounts),
  deviceEnrolled(Area.accounts),
  deviceRemoved(Area.accounts),
  categorySaved(Area.settings),
  settingsChanged(Area.settings);

  public enum Area {
    agenda,
    reception,
    summons,
    audiences,
    instructions,
    meetings,
    folders,
    directory,
    accounts,
    settings
  }

  final Area area;

  AuditAction(Area area) {
    this.area = area;
  }
}

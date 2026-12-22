import '../data/models.dart';
import '../l10n/app_localizations.dart';

/// "Ministre" or "Secrétaire général": who heads [office], for sentences
/// such as « Agenda du {head} ».
String headOf(AppLocalizations l, Office office) =>
    office == Office.sg ? l.headSg : l.headMinister;

/// The same, for a record's office id.
String headOfHost(AppLocalizations l, String hostId) =>
    headOf(l, Office.fromHost(hostId));

/// What an instruction says, or « Instruction vocale » when it was only
/// spoken.
String instructionName(AppLocalizations l, Instruction i) =>
    i.title.isEmpty ? l.voiceInstruction : i.title;

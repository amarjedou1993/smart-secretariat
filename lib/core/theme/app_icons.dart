// The icons of the app, drawn in the manner of Apple's: Cupertino Icons
// (MIT) wherever they hold the drawing, Phosphor Regular / Fill (MIT) for
// the few they lack (mosque, crown, armchair, megaphone…), whose line has
// the same weight. The fonts ship with the app, see assets/fonts/.

import 'package:flutter/widgets.dart';

/// Outlines: everywhere by default.
abstract final class AppIcons {
  static const addressBook = IconData(0xf742, fontFamily: 'CupertinoIcons');
  static const airplaneTilt = IconData(0xf4d4, fontFamily: 'CupertinoIcons');
  static const androidLogo = IconData(0xe008, fontFamily: 'Phosphor');
  static const armchair = IconData(0xe012, fontFamily: 'Phosphor');
  static const arrowBendUpLeft = IconData(0xf4c6, fontFamily: 'CupertinoIcons');
  static const arrowBendUpRight = IconData(
    0xf556,
    fontFamily: 'CupertinoIcons',
  );
  static const arrowClockwise = IconData(0xf49a, fontFamily: 'CupertinoIcons');
  static const arrowCounterClockwise = IconData(
    0xf21c,
    fontFamily: 'CupertinoIcons',
  );
  static const arrowDown = IconData(0xf35d, fontFamily: 'CupertinoIcons');
  static const arrowLeft = IconData(0xf4fd, fontFamily: 'CupertinoIcons');
  static const arrowRight = IconData(0xf50a, fontFamily: 'CupertinoIcons');
  static const arrowUUpLeft = IconData(0xf544, fontFamily: 'CupertinoIcons');
  static const arrowUp = IconData(0xf366, fontFamily: 'CupertinoIcons');
  static const arrowsDownUp = IconData(0xf51f, fontFamily: 'CupertinoIcons');
  static const arrowsIn = IconData(0xf37d, fontFamily: 'CupertinoIcons');
  static const arrowsVertical = IconData(0xf52a, fontFamily: 'CupertinoIcons');
  static const keypad = IconData(0xf5ed, fontFamily: 'CupertinoIcons');
  static const backspace = IconData(0xf621, fontFamily: 'CupertinoIcons');
  static const arrowsLeftRight = IconData(0xf50b, fontFamily: 'CupertinoIcons');
  static const bank = IconData(0xe0b4, fontFamily: 'Phosphor');
  static const bell = IconData(0xf3e1, fontFamily: 'CupertinoIcons');
  static const bellRinging = IconData(0xe5e8, fontFamily: 'Phosphor');
  static const bellSimpleSlash = IconData(0xf58c, fontFamily: 'CupertinoIcons');
  static const bookOpenText = IconData(0xf3e7, fontFamily: 'CupertinoIcons');
  static const briefcase = IconData(0xf5a1, fontFamily: 'CupertinoIcons');
  static const buildings = IconData(0xe102, fontFamily: 'Phosphor');
  static const calendarBlank = IconData(0xf5b0, fontFamily: 'CupertinoIcons');
  static const calendarCheck = IconData(0xf8b6, fontFamily: 'CupertinoIcons');
  static const calendarDots = IconData(0xf5b0, fontFamily: 'CupertinoIcons');
  static const calendarPlus = IconData(0xf5b2, fontFamily: 'CupertinoIcons');
  static const calendarStar = IconData(0xe8b2, fontFamily: 'Phosphor');
  static const calendarX = IconData(0xf5b1, fontFamily: 'CupertinoIcons');
  static const camera = IconData(0xf3f5, fontFamily: 'CupertinoIcons');
  static const cameraPlus = IconData(0xf3f5, fontFamily: 'CupertinoIcons');
  static const caretDown = IconData(0xf5d5, fontFamily: 'CupertinoIcons');
  static const caretLeft = IconData(0xf3d2, fontFamily: 'CupertinoIcons');
  static const caretRight = IconData(0xf3d3, fontFamily: 'CupertinoIcons');
  static const caretUpDown = IconData(0xf5e6, fontFamily: 'CupertinoIcons');
  static const chartBar = IconData(0xf5c5, fontFamily: 'CupertinoIcons');
  static const chatCircleText = IconData(0xf8bf, fontFamily: 'CupertinoIcons');
  static const check = IconData(0xf3fd, fontFamily: 'CupertinoIcons');
  static const checkCircle = IconData(0xf3fe, fontFamily: 'CupertinoIcons');
  static const checks = IconData(0xe53a, fontFamily: 'Phosphor');
  static const circleHalf = IconData(0xf5f0, fontFamily: 'CupertinoIcons');
  static const clipboardText = IconData(0xf914, fontFamily: 'CupertinoIcons');
  static const clock = IconData(0xf4be, fontFamily: 'CupertinoIcons');
  static const clockClockwise = IconData(0xe19e, fontFamily: 'Phosphor');
  static const clockCountdown = IconData(0xf868, fontFamily: 'CupertinoIcons');
  static const clockCounterClockwise = IconData(0xe1a0, fontFamily: 'Phosphor');
  static const cloudSlash = IconData(0xe1b6, fontFamily: 'Phosphor');
  static const columns = IconData(0xf7b3, fontFamily: 'CupertinoIcons');
  static const confetti = IconData(0xe81a, fontFamily: 'Phosphor');
  static const couch = IconData(0xe7f6, fontFamily: 'Phosphor');
  static const crown = IconData(0xe614, fontFamily: 'Phosphor');
  static const cursorClick = IconData(0xe7c8, fontFamily: 'Phosphor');
  static const desk = IconData(0xed16, fontFamily: 'Phosphor');
  static const deviceMobile = IconData(0xf8cf, fontFamily: 'CupertinoIcons');
  static const copy = IconData(0xf634, fontFamily: 'CupertinoIcons');
  static const desktop = IconData(0xf625, fontFamily: 'CupertinoIcons');
  static const deviceTablet = IconData(0xe1e6, fontFamily: 'Phosphor');
  static const devices = IconData(0xf8cd, fontFamily: 'CupertinoIcons');
  static const doorOpen = IconData(0xe7e6, fontFamily: 'Phosphor');
  static const dotsNine = IconData(0xe1fc, fontFamily: 'Phosphor');
  static const dotsSixVertical = IconData(0xeae2, fontFamily: 'Phosphor');
  static const dotsThree = IconData(0xf46a, fontFamily: 'CupertinoIcons');
  static const downloadSimple = IconData(0xf7f9, fontFamily: 'CupertinoIcons');
  static const envelopeSimple = IconData(0xf422, fontFamily: 'CupertinoIcons');
  static const equals = IconData(0xf64f, fontFamily: 'CupertinoIcons');
  static const eye = IconData(0xf424, fontFamily: 'CupertinoIcons');
  static const eyeSlash = IconData(0xf662, fontFamily: 'CupertinoIcons');
  static const fileArrowUp = IconData(0xf528, fontFamily: 'CupertinoIcons');
  static const fileDashed = IconData(0xe704, fontFamily: 'Phosphor');
  static const filePdf = IconData(0xf637, fontFamily: 'CupertinoIcons');
  static const fileText = IconData(0xf638, fontFamily: 'CupertinoIcons');
  static const flag = IconData(0xf42c, fontFamily: 'CupertinoIcons');
  static const flagBanner = IconData(0xf42c, fontFamily: 'CupertinoIcons');
  static const funnelSimple = IconData(0xf6e2, fontFamily: 'CupertinoIcons');
  static const gavel = IconData(0xf6a9, fontFamily: 'CupertinoIcons');
  static const gearSix = IconData(0xf43c, fontFamily: 'CupertinoIcons');
  static const gitCommit = IconData(0xe27a, fontFamily: 'Phosphor');
  static const gridNine = IconData(0xf806, fontFamily: 'CupertinoIcons');
  static const handArrowUp = IconData(0xf6b1, fontFamily: 'CupertinoIcons');
  static const handWaving = IconData(0xf6b1, fontFamily: 'CupertinoIcons');
  static const handshake = IconData(0xe582, fontFamily: 'Phosphor');
  static const hardDrives = IconData(0xe2a0, fontFamily: 'Phosphor');
  static const headset = IconData(0xf6bb, fontFamily: 'CupertinoIcons');
  static const hourglass = IconData(0xf6c7, fontFamily: 'CupertinoIcons');
  static const hourglassMedium = IconData(0xf6c7, fontFamily: 'CupertinoIcons');
  static const identificationBadge = IconData(
    0xf753,
    fontFamily: 'CupertinoIcons',
  );
  static const info = IconData(0xf44c, fontFamily: 'CupertinoIcons');
  static const key = IconData(0xe2d6, fontFamily: 'Phosphor');
  static const lightning = IconData(0xf593, fontFamily: 'CupertinoIcons');
  static const list = IconData(0xf6e1, fontFamily: 'CupertinoIcons');
  static const listBullets = IconData(0xf6e8, fontFamily: 'CupertinoIcons');
  static const lockSimple = IconData(0xf4c8, fontFamily: 'CupertinoIcons');
  static const lockSimpleOpen = IconData(0xf6fa, fontFamily: 'CupertinoIcons');
  static const magnifyingGlass = IconData(0xf4a5, fontFamily: 'CupertinoIcons');
  static const mapPin = IconData(0xf706, fontFamily: 'CupertinoIcons');
  static const megaphoneSimple = IconData(0xe642, fontFamily: 'Phosphor');
  static const microphone = IconData(0xf460, fontFamily: 'CupertinoIcons');
  static const microphoneSlash = IconData(0xf45f, fontFamily: 'CupertinoIcons');
  static const microphoneStage = IconData(0xf725, fontFamily: 'CupertinoIcons');
  static const minus = IconData(0xf70f, fontFamily: 'CupertinoIcons');
  static const moon = IconData(0xf716, fontFamily: 'CupertinoIcons');
  static const moonStars = IconData(0xf71a, fontFamily: 'CupertinoIcons');
  static const mosque = IconData(0xecee, fontFamily: 'Phosphor');
  static const newspaper = IconData(0xe344, fontFamily: 'Phosphor');
  static const note = IconData(0xf638, fontFamily: 'CupertinoIcons');
  static const notePencil = IconData(0xf417, fontFamily: 'CupertinoIcons');
  static const paperPlaneRight = IconData(0xf733, fontFamily: 'CupertinoIcons');
  static const paperPlaneTilt = IconData(0xf733, fontFamily: 'CupertinoIcons');
  static const pencilSimple = IconData(0xf37e, fontFamily: 'CupertinoIcons');
  static const personSimpleWalk = IconData(0xe73a, fontFamily: 'Phosphor');
  static const phone = IconData(0xf4b8, fontFamily: 'CupertinoIcons');
  static const phoneIncoming = IconData(0xf759, fontFamily: 'CupertinoIcons');
  static const phoneOutgoing = IconData(0xf75b, fontFamily: 'CupertinoIcons');
  static const phoneX = IconData(0xf75f, fontFamily: 'CupertinoIcons');
  static const plus = IconData(0xf489, fontFamily: 'CupertinoIcons');
  static const plusCircle = IconData(0xf48a, fontFamily: 'CupertinoIcons');
  static const printer = IconData(0xf786, fontFamily: 'CupertinoIcons');
  static const prohibit = IconData(0xf727, fontFamily: 'CupertinoIcons');
  static const pushPin = IconData(0xf76b, fontFamily: 'CupertinoIcons');
  static const question = IconData(0xf78f, fontFamily: 'CupertinoIcons');
  static const repeat = IconData(0xf7bf, fontFamily: 'CupertinoIcons');
  static const rows = IconData(0xf7aa, fontFamily: 'CupertinoIcons');
  static const scales = IconData(0xe750, fontFamily: 'Phosphor');
  static const sealCheck = IconData(0xf5cb, fontFamily: 'CupertinoIcons');
  static const shieldCheck = IconData(0xf5cd, fontFamily: 'CupertinoIcons');
  static const sidebarSimple = IconData(0xf7d6, fontFamily: 'CupertinoIcons');
  static const signIn = IconData(0xf90e, fontFamily: 'CupertinoIcons');
  static const share = IconData(0xf4ca, fontFamily: 'CupertinoIcons');
  static const signOut = IconData(0xf90c, fontFamily: 'CupertinoIcons');
  static const signature = IconData(0xf7d8, fontFamily: 'CupertinoIcons');
  static const sparkle = IconData(0xf7e8, fontFamily: 'CupertinoIcons');
  static const speakerHigh = IconData(0xf7eb, fontFamily: 'CupertinoIcons');
  static const speakerSlash = IconData(0xf7ee, fontFamily: 'CupertinoIcons');
  static const squaresFour = IconData(0xf804, fontFamily: 'CupertinoIcons');
  static const starAndCrescent = IconData(0xecf4, fontFamily: 'Phosphor');
  static const sun = IconData(0xf4b6, fontFamily: 'CupertinoIcons');
  static const sunHorizon = IconData(0xf83e, fontFamily: 'CupertinoIcons');
  static const television = IconData(0xf881, fontFamily: 'CupertinoIcons');
  static const ticket = IconData(0xf916, fontFamily: 'CupertinoIcons');
  static const timer = IconData(0xf868, fontFamily: 'CupertinoIcons');
  static const toggleRight = IconData(0xe676, fontFamily: 'Phosphor');
  static const translate = IconData(0xe4a2, fontFamily: 'Phosphor');
  static const trash = IconData(0xf4c4, fontFamily: 'CupertinoIcons');
  static const tray = IconData(0xf871, fontFamily: 'CupertinoIcons');
  static const trayArrowDown = IconData(0xf874, fontFamily: 'CupertinoIcons');
  static const trendDown = IconData(0xf4f4, fontFamily: 'CupertinoIcons');
  static const trendUp = IconData(0xf534, fontFamily: 'CupertinoIcons');
  static const uploadSimple = IconData(0xf4ca, fontFamily: 'CupertinoIcons');
  static const user = IconData(0xf47d, fontFamily: 'CupertinoIcons');
  static const userCheck = IconData(0xf748, fontFamily: 'CupertinoIcons');
  static const userCircle = IconData(0xf419, fontFamily: 'CupertinoIcons');
  static const userCircleDashed = IconData(0xec36, fontFamily: 'Phosphor');
  static const userCircleGear = IconData(0xe4c6, fontFamily: 'Phosphor');
  static const userFocus = IconData(0xe6fc, fontFamily: 'Phosphor');
  static const userMinus = IconData(0xf744, fontFamily: 'CupertinoIcons');
  static const userPlus = IconData(0xf47f, fontFamily: 'CupertinoIcons');
  static const userSwitch = IconData(0xe756, fontFamily: 'Phosphor');
  static const usersFour = IconData(0xf47b, fontFamily: 'CupertinoIcons');
  static const usersThree = IconData(0xf740, fontFamily: 'CupertinoIcons');
  static const warning = IconData(0xf660, fontFamily: 'CupertinoIcons');
  static const warningCircle = IconData(0xf658, fontFamily: 'CupertinoIcons');
  static const wifiSlash = IconData(0xf89d, fontFamily: 'CupertinoIcons');
  static const x = IconData(0xf404, fontFamily: 'CupertinoIcons');
}

/// Solid forms: coloured tiles, the chosen tab, playing and calling.
abstract final class AppIconsFill {
  static const bank = IconData(0xe0b4, fontFamily: 'PhosphorFill');
  static const starAndCrescent = IconData(0xecf4, fontFamily: 'PhosphorFill');
  static const tag = IconData(0xf48d, fontFamily: 'CupertinoIcons');
  static const airplaneTilt = IconData(0xf4d4, fontFamily: 'CupertinoIcons');
  static const armchair = IconData(0xe012, fontFamily: 'PhosphorFill');
  static const bellRinging = IconData(0xe5e8, fontFamily: 'PhosphorFill');
  static const briefcase = IconData(0xf5a2, fontFamily: 'CupertinoIcons');
  static const broadcast = IconData(0xf4dc, fontFamily: 'CupertinoIcons');
  static const buildings = IconData(0xe102, fontFamily: 'PhosphorFill');
  static const calendarBlank = IconData(0xf5b0, fontFamily: 'CupertinoIcons');
  static const calendarCheck = IconData(0xf8b6, fontFamily: 'CupertinoIcons');
  static const calendarStar = IconData(0xe8b2, fontFamily: 'PhosphorFill');
  static const calendarX = IconData(0xf5b1, fontFamily: 'CupertinoIcons');
  static const camera = IconData(0xf3f6, fontFamily: 'CupertinoIcons');
  static const chartBar = IconData(0xf5c6, fontFamily: 'CupertinoIcons');
  static const chatsCircle = IconData(0xf8bd, fontFamily: 'CupertinoIcons');
  static const checkCircle = IconData(0xf3ff, fontFamily: 'CupertinoIcons');
  static const checkSquare = IconData(0xf5d0, fontFamily: 'CupertinoIcons');
  static const circle = IconData(0xf400, fontFamily: 'CupertinoIcons');
  static const clipboardText = IconData(0xf915, fontFamily: 'CupertinoIcons');
  static const clock = IconData(0xf403, fontFamily: 'CupertinoIcons');
  static const clockCounterClockwise = IconData(
    0xe1a0,
    fontFamily: 'PhosphorFill',
  );
  static const crown = IconData(0xe614, fontFamily: 'PhosphorFill');
  static const deviceTablet = IconData(0xe1e6, fontFamily: 'PhosphorFill');
  static const fileText = IconData(0xf639, fontFamily: 'CupertinoIcons');
  static const flagBanner = IconData(0xf66f, fontFamily: 'CupertinoIcons');
  static const gearSix = IconData(0xf43d, fontFamily: 'CupertinoIcons');
  static const handWaving = IconData(0xf6b2, fontFamily: 'CupertinoIcons');
  static const identificationBadge = IconData(
    0xf754,
    fontFamily: 'CupertinoIcons',
  );
  static const lightning = IconData(0xf598, fontFamily: 'CupertinoIcons');
  static const megaphoneSimple = IconData(0xe642, fontFamily: 'PhosphorFill');
  static const microphone = IconData(0xf461, fontFamily: 'CupertinoIcons');
  static const microphoneSlash = IconData(0xf70e, fontFamily: 'CupertinoIcons');
  static const microphoneStage = IconData(0xf725, fontFamily: 'CupertinoIcons');
  static const minusCircle = IconData(0xf710, fontFamily: 'CupertinoIcons');
  static const moon = IconData(0xf719, fontFamily: 'CupertinoIcons');
  static const moonStars = IconData(0xf71b, fontFamily: 'CupertinoIcons');
  static const notePencil = IconData(0xf417, fontFamily: 'CupertinoIcons');
  static const paperPlaneTilt = IconData(0xf734, fontFamily: 'CupertinoIcons');
  static const pause = IconData(0xf478, fontFamily: 'CupertinoIcons');
  static const phone = IconData(0xf4b9, fontFamily: 'CupertinoIcons');
  static const phoneIncoming = IconData(0xf759, fontFamily: 'CupertinoIcons');
  static const phoneX = IconData(0xf762, fontFamily: 'CupertinoIcons');
  static const play = IconData(0xf488, fontFamily: 'CupertinoIcons');
  static const pushPin = IconData(0xf76c, fontFamily: 'CupertinoIcons');
  static const scales = IconData(0xe750, fontFamily: 'PhosphorFill');
  static const sealCheck = IconData(0xf5cc, fontFamily: 'CupertinoIcons');
  static const shieldCheck = IconData(0xf5ce, fontFamily: 'CupertinoIcons');
  static const shieldStar = IconData(0xf7d0, fontFamily: 'CupertinoIcons');
  static const signature = IconData(0xf7d8, fontFamily: 'CupertinoIcons');
  static const speakerHigh = IconData(0xf7ec, fontFamily: 'CupertinoIcons');
  static const squaresFour = IconData(0xf805, fontFamily: 'CupertinoIcons');
  static const stop = IconData(0xf82b, fontFamily: 'CupertinoIcons');
  static const sun = IconData(0xf4b7, fontFamily: 'CupertinoIcons');
  static const sunHorizon = IconData(0xf83f, fontFamily: 'CupertinoIcons');
  static const television = IconData(0xf884, fontFamily: 'CupertinoIcons');
  static const tray = IconData(0xf878, fontFamily: 'CupertinoIcons');
  static const userCircle = IconData(0xf74d, fontFamily: 'CupertinoIcons');
  static const userCirclePlus = IconData(0xf74b, fontFamily: 'CupertinoIcons');
  static const toggleRight = IconData(0xe676, fontFamily: 'PhosphorFill');
  static const usersFour = IconData(0xf47c, fontFamily: 'CupertinoIcons');
  static const usersThree = IconData(0xf741, fontFamily: 'CupertinoIcons');
  static const warningCircle = IconData(0xf659, fontFamily: 'CupertinoIcons');
  static const xCircle = IconData(0xf36e, fontFamily: 'CupertinoIcons');
}

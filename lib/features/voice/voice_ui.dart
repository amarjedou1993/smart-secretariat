import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart' show fileRepositoryProvider;
import '../../app/staff.dart' show VoiceNote;
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../core/voice_recorder.dart';
import '../../data/models.dart' show Recording;
import '../../l10n/app_localizations.dart';

String clock(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// Records a spoken instruction, in one or several parts: the microphone,
/// the voice drawn live, then every recording to hear again or delete before
/// it leaves.
class VoiceBox extends ConsumerStatefulWidget {
  const VoiceBox({
    super.key,
    required this.notes,
    required this.onChanged,
    this.onRecording,
    this.large = false,
  });
  final List<VoiceNote> notes;
  final ValueChanged<List<VoiceNote>> onChanged;

  /// True while the microphone is open: the form cannot be sent then.
  final ValueChanged<bool>? onRecording;

  /// A big microphone in the centre (« Instruction vocale »), else a row.
  final bool large;

  @override
  ConsumerState<VoiceBox> createState() => _VoiceBoxState();
}

class _VoiceBoxState extends ConsumerState<VoiceBox> {
  late final VoiceRecorder _recorder = ref.read(voiceRecorderProvider);
  final _levels = <double>[];
  StreamSubscription<double>? _sub;
  Timer? _tick;
  var _elapsed = Duration.zero;
  bool _on = false;
  bool _busy = false;
  bool _refused = false;

  /// The recording deleted last, and its place: one touch brings it back.
  (int, VoiceNote)? _deleted;

  @override
  void initState() {
    super.initState();
    // Kept alive with this box.
    ref.listenManual(voiceRecorderProvider, (_, _) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    _tick?.cancel();
    if (_on) {
      unawaited(_recorder.cancel());
      scheduleMicrotask(() => voiceRecording.value = false);
    }
    super.dispose();
  }

  Future<void> _start() async {
    if (_busy || _on || !mounted) return;
    // The microphone must not hear what is being played.
    ref.read(voiceFloorProvider).value = null;
    setState(() {
      _busy = true;
      _refused = false;
      _deleted = null;
    });
    var ok = false;
    try {
      ok = await _recorder.start();
    } on Object {
      ok = false;
    }
    if (!mounted) {
      if (ok) unawaited(_recorder.cancel());
      return;
    }
    if (!ok) {
      setState(() {
        _busy = false;
        _refused = true;
      });
      return;
    }
    HapticFeedback.mediumImpact();
    _levels.clear();
    _elapsed = Duration.zero;
    _sub = _recorder.level.listen((v) => setState(() => _levels.add(v)));
    final since = DateTime.now();
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      setState(() => _elapsed = DateTime.now().difference(since));
      if (_elapsed.inSeconds >= maxVoiceSeconds) _stop();
    });
    setState(() {
      _busy = false;
      _on = true;
    });
    voiceRecording.value = true;
    widget.onRecording?.call(true);
  }

  Future<void> _stop() async {
    if (!_on || _busy) return;
    _busy = true;
    _tick?.cancel();
    unawaited(_sub?.cancel());
    HapticFeedback.mediumImpact();
    VoiceNote? note;
    try {
      note = await _recorder.stop();
    } on Object {
      note = null;
    }
    _on = false;
    voiceRecording.value = false;
    if (!mounted) return;
    setState(() => _busy = false);
    widget.onRecording?.call(false);
    if (note != null) widget.onChanged([...widget.notes, note]);
  }

  void _delete(int i) {
    HapticFeedback.selectionClick();
    setState(() => _deleted = (i, widget.notes[i]));
    widget.onChanged([...widget.notes]..removeAt(i));
  }

  void _restore() {
    final (i, note) = _deleted!;
    setState(() => _deleted = null);
    widget.onChanged([...widget.notes]..insert(i, note));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final notes = widget.notes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notes.isNotEmpty) ...[
          DetailBox(
            rows: [
              for (final (i, n) in notes.indexed)
                VoiceBar(
                  key: ObjectKey(n.bytes),
                  number: notes.length > 1 ? i + 1 : null,
                  seconds: n.seconds,
                  load: () async => n.bytes,
                  deletable: true,
                  onDelete: _on || _busy ? null : () => _delete(i),
                ),
            ],
          ),
          const SizedBox(height: Space.s),
        ],
        if (_deleted != null)
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                Expanded(child: Text(l.voiceDeleted, style: text.bodySmall)),
                TextButton(onPressed: _restore, child: Text(l.undo)),
              ],
            ),
          ),
        if (notes.isEmpty && widget.large)
          _large(l, text)
        else if (_on || notes.isEmpty)
          _row(l, text)
        else if (notes.length < maxRecordings)
          PillButton(
            label: l.voiceAdd,
            kind: PillKind.ghost,
            icon: const Icon(AppIcons.microphone, size: 18),
            busy: _busy,
            onPressed: _busy ? null : _start,
          ),
        if (_refused)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Semantics(
              liveRegion: true,
              child: Text(
                l.voiceRefused,
                textAlign: widget.large ? TextAlign.center : null,
                style: text.bodySmall?.copyWith(color: Palette.urgent),
              ),
            ),
          ),
      ],
    );
  }

  Widget _disc(double size) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: _on ? Palette.redFill : Palette.ink,
    ),
    child: Icon(
      _on ? AppIconsFill.stop : AppIconsFill.microphone,
      color: _on ? Palette.onRed : Palette.onInk,
      size: size * .45,
    ),
  );

  Widget _wave() => SizedBox(
    height: 36,
    child: CustomPaint(
      painter: _LivePainter(
        [..._levels],
        Palette.urgent,
        rtl: Directionality.of(context) == TextDirection.rtl,
      ),
    ),
  );

  Widget _time(TextStyle? style) => Text(
    clock(_elapsed),
    textDirection: TextDirection.ltr,
    style: style?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
  );

  Widget _button(AppLocalizations l, Widget child) => Semantics(
    button: true,
    label: _on ? l.voiceStop : l.voiceStart,
    onTap: _on ? _stop : _start,
    excludeSemantics: true,
    child: child,
  );

  /// Nothing said yet: the microphone alone, in the centre.
  Widget _large(AppLocalizations l, TextTheme text) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.m, 17, Space.m, Space.m),
    child: Column(
      children: [
        _button(
          l,
          Pressable(
            onTap: _busy ? null : (_on ? _stop : _start),
            radius: 44,
            child: _disc(88),
          ),
        ),
        const Padding(padding: EdgeInsets.only(top: 14)),
        // One height for both states, so the form below never jumps.
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 66),
          child: _on
              ? Column(
                  children: [
                    SizedBox(width: 220, child: _wave()),
                    _time(text.titleMedium),
                  ],
                )
              : ExcludeSemantics(
                  child: Column(
                    children: [
                      Text(
                        l.voiceStart,
                        style: text.titleMedium?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        l.voiceStartHint,
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(
                          fontSize: 14,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    ),
  );

  Widget _row(AppLocalizations l, TextTheme text) => _button(
    l,
    Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: _busy ? null : (_on ? _stop : _start),
        borderRadius: BorderRadius.circular(Radii.inner),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
          decoration: BoxDecoration(
            color: _on ? Palette.urgentSoft : Palette.card,
            borderRadius: BorderRadius.circular(Radii.boxPhone),
          ),
          child: Row(
            children: [
              _disc(52),
              const Padding(padding: EdgeInsets.only(left: 14)),
              Expanded(
                child: _on
                    ? _wave()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.voiceStart,
                            style: text.titleSmall?.copyWith(
                              fontSize: 15,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            l.voiceStartHint,
                            style: text.bodySmall?.copyWith(
                              fontSize: 14,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ),
              ),
              if (_on) ...[
                const SizedBox(width: Space.m),
                _time(text.titleSmall),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _LivePainter extends CustomPainter {
  _LivePainter(this.levels, this.color, {required this.rtl});
  final List<double> levels;
  final Color color;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 5.0;
    final p = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final n = min(levels.length, size.width ~/ step);
    for (var i = 0; i < n; i++) {
      final v = levels[levels.length - n + i];
      final h = 3 + v * (size.height - 6);
      final x = rtl ? size.width - i * step - 2 : i * step + 2;
      canvas.drawLine(
        Offset(x, (size.height - h) / 2),
        Offset(x, (size.height + h) / 2),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_LivePainter old) => true;
}

/// The recordings of an instruction that was sent.
class VoiceList extends ConsumerWidget {
  const VoiceList(this.recordings, {super.key});
  final List<Recording> recordings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DetailBox(
      rows: [
        for (final (i, r) in recordings.indexed)
          VoiceBar(
            key: ValueKey(r.file),
            number: recordings.length > 1 ? i + 1 : null,
            seconds: r.seconds,
            load: () => ref.read(fileRepositoryProvider).read(r.file),
          ),
      ],
    );
  }
}

/// One recording to listen to: play, how far it is, how long it lasts. One
/// row of a [DetailBox].
class VoiceBar extends ConsumerStatefulWidget {
  const VoiceBar({
    super.key,
    required this.seconds,
    required this.load,
    this.number,
    this.deletable = false,
    this.onDelete,
  });

  final int seconds;
  final Future<Uint8List> Function() load;

  /// Its place, when there are several.
  final int? number;

  /// Shows the bin; [onDelete] is null while it cannot be used.
  final bool deletable;
  final VoidCallback? onDelete;

  @override
  ConsumerState<VoiceBar> createState() => _VoiceBarState();
}

enum _Play { idle, loading, playing, paused, failed }

class _VoiceBarState extends ConsumerState<VoiceBar> {
  late final _floor = ref.read(voiceFloorProvider);
  VoicePlayer? _player;
  final _subs = <StreamSubscription<void>>[];
  var _state = _Play.idle;
  var _at = Duration.zero;

  @override
  void initState() {
    super.initState();
    _floor.addListener(_yield);
  }

  @override
  void dispose() {
    _floor.removeListener(_yield);
    for (final s in _subs) {
      s.cancel();
    }
    _player?.dispose();
    super.dispose();
  }

  /// Another recording plays, or the microphone opens.
  void _yield() {
    if (_floor.value == this || _state != _Play.playing) return;
    unawaited(_player?.pause());
    setState(() => _state = _Play.paused);
  }

  Future<void> _tap() async {
    HapticFeedback.selectionClick();
    switch (_state) {
      case _Play.loading:
        return;
      case _Play.playing:
        await _player?.pause();
        if (mounted) setState(() => _state = _Play.paused);
      case _Play.paused:
        _floor.value = this;
        setState(() => _state = _Play.playing);
        await _player?.resume();
      case _Play.idle || _Play.failed:
        _floor.value = this;
        setState(() => _state = _Play.loading);
        try {
          final bytes = await widget.load();
          if (!mounted) return;
          // Something else was started while it loaded.
          if (_floor.value != this) {
            return setState(() => _state = _Play.idle);
          }
          var p = _player;
          if (p == null) {
            p = _player = ref.read(voicePlayerProvider)();
            _subs
              ..add(p.position.listen((d) => setState(() => _at = d)))
              ..add(
                p.ended.listen(
                  (_) => setState(() {
                    _state = _Play.idle;
                    _at = Duration.zero;
                  }),
                ),
              );
          }
          setState(() => _state = _Play.playing);
          await p.play(bytes);
        } on Object {
          if (mounted) setState(() => _state = _Play.failed);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final total = Duration(seconds: widget.seconds);
    final part = total.inMilliseconds == 0
        ? 0.0
        : (_at.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    final playing = _state == _Play.playing;
    final started = playing || _state == _Play.paused;
    final name = widget.number == null
        ? ''
        : '${l.voiceNumber(widget.number!)}, ';
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label:
                '$name${playing ? l.voicePause : l.voiceListen}, ${clock(total)}',
            onTap: _tap,
            excludeSemantics: true,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: _tap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.sm,
                    vertical: Space.s,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Palette.ink,
                        ),
                        child: _state == _Play.loading
                            ? Padding(
                                padding: const EdgeInsets.all(12),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Palette.onInk,
                                ),
                              )
                            : Icon(
                                playing
                                    ? AppIconsFill.pause
                                    : AppIconsFill.play,
                                size: 18,
                                color: Palette.onInk,
                              ),
                      ),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: _state == _Play.failed
                            ? Text(
                                l.voiceFailed,
                                style: text.bodySmall?.copyWith(
                                  color: Palette.urgent,
                                ),
                              )
                            : SizedBox(
                                height: 28,
                                child: CustomPaint(
                                  painter: _BarPainter(
                                    part,
                                    Palette.text,
                                    Palette.placeholder,
                                    seed: widget.seconds + (widget.number ?? 0),
                                    rtl:
                                        Directionality.of(context) ==
                                        TextDirection.rtl,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(width: Space.sm),
                      Text(
                        clock(started ? _at : total),
                        textDirection: TextDirection.ltr,
                        style: text.labelMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.deletable)
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            tooltip: widget.number == null
                ? l.voiceDiscard
                : '${l.voiceDiscard} (${widget.number})',
            onPressed: widget.onDelete,
            icon: const Icon(AppIcons.trash, size: 20),
            color: Palette.muted,
          ),
      ],
    );
  }
}

/// A calm drawing of a voice; the part heard is darker. The shape is
/// decorative: the real levels are not stored.
class _BarPainter extends CustomPainter {
  _BarPainter(
    this.part,
    this.on,
    this.off, {
    required this.seed,
    required this.rtl,
  });
  final double part;
  final Color on;
  final Color off;
  final int seed;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 5.0;
    final n = size.width ~/ step;
    final r = Random(seed);
    for (var i = 0; i < n; i++) {
      final wave = .35 + .3 * sin(i * .55 + seed).abs() + .35 * r.nextDouble();
      final h = 4 + wave * (size.height - 6);
      final x = rtl ? size.width - i * step - 2 : i * step + 2;
      canvas.drawLine(
        Offset(x, (size.height - h) / 2),
        Offset(x, (size.height + h) / 2),
        Paint()
          ..color = i / n < part ? on : off
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.part != part || old.on != on;
}

/// Opens the microphone: a wide button nobody can miss, on the home of the
/// Minister and the SG and at the top of « Instructions ».
class VoiceInstructionCard extends StatelessWidget {
  const VoiceInstructionCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final phone = isPhoneWidth(context);
    return Pressable(
      onTap: onTap,
      radius: cardRadius(context),
      semanticLabel: '${l.voiceInstruction}. ${l.voiceInstructionHint}',
      child: ExcludeSemantics(
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: phone ? 13 : 17,
            vertical: phone ? 13 : 17,
          ),
          decoration: cardDecoration(context),
          child: Row(
            children: [
              Container(
                width: phone ? 48 : 56,
                height: phone ? 48 : 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Palette.ink,
                ),
                child: Icon(
                  AppIconsFill.microphone,
                  size: phone ? 24 : 28,
                  color: Palette.onInk,
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Seat(
                      upright: -1.3,
                      big: -.8,
                      child: Text(
                        l.voiceInstruction,
                        style: titleTracking(
                          context,
                          text.titleMedium?.copyWith(
                            fontSize: boxTitleSize(context),
                            height: isArabic(context) ? 1.25 : null,
                            letterSpacing: -.022 * boxTitleSize(context),
                            fontWeight: FontWeight.w700,
                            color: BoxTone.instructions.ink,
                          ),
                          -.02,
                        ),
                      ),
                    ),
                    Seat(
                      phone: 1.5,
                      upright: -.6,
                      big: -1.3,
                      child: Text(
                        l.voiceInstructionHint,
                        style: text.bodySmall?.copyWith(color: Palette.muted),
                      ),
                    ),
                    if (phone && !isArabic(context))
                      const Padding(padding: EdgeInsets.only(top: 4)),
                  ],
                ),
              ),
              const SizedBox(width: Space.s),
              // A voice, drawn: says « speak » before a word is read.
              for (final h in const [12.0, 24.0, 16.0, 32.0, 20.0, 8.0])
                Container(
                  width: 4,
                  height: h,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: BoxTone.instructions.fill,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              const Padding(padding: EdgeInsetsDirectional.only(end: 2)),
            ],
          ),
        ),
      ),
    );
  }
}

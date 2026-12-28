import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'gen/dice.dart';
import 'gen/dungeon.dart';
import 'gen/forest.dart';
import 'gen/person.dart';
import 'kept_store.dart';
import 'ui/people_page.dart';
import 'ui/place_page.dart';
import 'ui/theme.dart';

void main() => runApp(CairnTablesApp(store: KeptStore()));

class CairnTablesApp extends StatelessWidget {
  const CairnTablesApp({
    super.key,
    required this.store,
    this.newDice = Dice.new,
  });
  final KeptStore store;

  /// Replaced in tests to get repeatable rolls.
  final Dice Function() newDice;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Cairn Tables',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    home: Home(store: store, newDice: newDice),
  );
}

/// The four things that can be rolled.
enum Roll {
  npcs('NPCs', Icons.people_alt_outlined),
  hirelings('Hirelings', Icons.backpack_outlined),
  forest('Forest', Icons.forest_outlined),
  dungeon('Dungeon', Icons.castle_outlined);

  const Roll(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// One rolled result. [value] is a list of people, a forest or a dungeon.
class Result {
  Result(this.roll, this.value);
  final Roll roll;
  final Object value;

  String get title => switch (value) {
    Forest f => f.name,
    Dungeon d => d.name,
    _ => 'Five ${roll == Roll.npcs ? 'NPCs' : 'hirelings'}',
  };

  String toText() => switch (value) {
    Forest f => f.toText(),
    Dungeon d => d.toText(),
    List<Person> p => p.map((x) => x.toText()).join('\n\n'),
    _ => '',
  };
}

class Home extends StatefulWidget {
  const Home({super.key, required this.store, required this.newDice});
  final KeptStore store;
  final Dice Function() newDice;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final List<Result> _history = [];
  int _at = -1;
  bool _showKept = false;
  final _bodyKey = GlobalKey();
  late final List<Person> _kept = widget.store.load();

  Result? get _result => _at < 0 ? null : _history[_at];

  void _roll(Roll roll) {
    final d = widget.newDice();
    final value = switch (roll) {
      Roll.npcs => rollNpcs(d),
      Roll.hirelings => rollHirelings(d),
      Roll.forest => Forest.roll(d),
      Roll.dungeon => Dungeon.roll(d),
    };
    setState(() {
      _history.add(Result(roll, value));
      if (_history.length > 100) _history.removeAt(0);
      _at = _history.length - 1;
      _showKept = false;
    });
  }

  void _step(int by) => setState(() => _at += by);

  void _toggleKept(Person p) {
    setState(() => _kept.contains(p) ? _kept.remove(p) : _kept.add(p));
    if (!widget.store.save(_kept)) {
      _say('Could not save your kept characters.');
    }
  }

  Future<void> _copy(String text, String what) async {
    await Clipboard.setData(ClipboardData(text: text));
    _say('Copied $what.');
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          width: min(380, MediaQuery.sizeOf(context).width - 24),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    // The key keeps the page as it is when a phone is turned on its side.
    final layout = AppLayout.of(context);
    final body = KeyedSubtree(key: _bodyKey, child: _body(layout));
    final hasHeader = _showKept || _result != null;
    return switch (layout) {
      AppLayout.wide => Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sidebar(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasHeader) _header(),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
      ),
      AppLayout.phone => Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _phoneHeader(),
              Expanded(child: body),
              if (!hasHeader)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Credits(color: AppColors.muted),
                ),
            ],
          ),
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_showKept && _result != null) _phoneActions(),
            _bar(),
          ],
        ),
      ),
      AppLayout.phoneSideways => Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _rail(),
            Expanded(
              child: SafeArea(
                left: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hasHeader) _header(short: true),
                    Expanded(child: body),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    };
  }

  /// The four rolls and the kept characters, for the phone layouts.
  List<Widget> _tabs() {
    final current = _showKept ? null : _result?.roll;
    return [
      for (final r in Roll.values)
        _Tab(
          icon: r.icon,
          label: r.label,
          selected: r == current,
          onPressed: () => _roll(r),
        ),
      _Tab(
        icon: Icons.bookmark_border,
        label: _kept.isEmpty ? 'Kept' : 'Kept (${_kept.length})',
        selected: _showKept,
        onPressed: () => setState(() => _showKept = true),
      ),
    ];
  }

  Widget _bar() => Material(
    color: AppColors.side,
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 60,
        child: Row(children: [for (final t in _tabs()) Expanded(child: t)]),
      ),
    ),
  );

  Widget _rail() => Material(
    color: AppColors.side,
    child: SafeArea(
      right: false,
      child: SizedBox(
        width: 84,
        child: SingleChildScrollView(
          child: Column(
            children: [
              for (final t in [
                ..._tabs(),
                _Tab(
                  icon: Icons.info_outline,
                  label: 'Credits',
                  selected: false,
                  onPressed: _showCredits,
                ),
              ])
                SizedBox(height: 58, width: 84, child: t),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _phoneHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 4, 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            _showKept ? 'Kept characters' : _result?.title ?? 'Cairn Tables',
            style: AppText.title.copyWith(fontSize: 24),
          ),
        ),
        if (_showKept && _kept.isNotEmpty)
          IconButton(
            tooltip: 'Copy all',
            onPressed: _copyKept,
            icon: const Icon(Icons.copy_outlined),
          ),
        IconButton(
          tooltip: 'Credits',
          onPressed: _showCredits,
          icon: const Icon(Icons.info_outline),
        ),
      ],
    ),
  );

  /// Kept at the bottom of the screen, where a thumb can reach.
  Widget _phoneActions() => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.card,
      border: Border(top: BorderSide(color: AppColors.rule)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
      child: Row(
        children: [
          ..._stepButtons(),
          _copyIcon(),
          const Spacer(),
          SizedBox(height: 48, child: _rollAgain()),
        ],
      ),
    ),
  );

  void _showCredits() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Credits', style: AppText.section),
      content: const SingleChildScrollView(
        child: Credits(color: AppColors.ink, size: 15),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Widget _sidebar() {
    final current = _showKept ? null : _result?.roll;
    return Container(
      width: 196,
      color: AppColors.side,
      // Scrolls when the window is too short for the buttons and credits.
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
              child: _sidebarContents(current),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarContents(Roll? current) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 6, bottom: 20),
        child: Text(
          'Cairn Tables',
          style: AppText.name.copyWith(color: Colors.white, fontSize: 23),
        ),
      ),
      for (final r in Roll.values)
        _SideButton(
          icon: r.icon,
          label: r.label,
          selected: r == current,
          tooltip: switch (r) {
            Roll.npcs => 'Roll five NPCs',
            Roll.hirelings => 'Roll five hirelings',
            Roll.forest => 'Roll a forest',
            Roll.dungeon => 'Roll a dungeon',
          },
          onPressed: () => _roll(r),
        ),
      const Divider(color: Color(0xFF3C5048), height: 28),
      _SideButton(
        icon: Icons.bookmark_border,
        label: _kept.isEmpty ? 'Kept' : 'Kept (${_kept.length})',
        selected: _showKept,
        tooltip: 'Characters you have kept',
        onPressed: () => setState(() => _showKept = true),
      ),
      const Spacer(),
      const Credits(color: Color(0xFFA9BBB1)),
    ],
  );

  void _copyKept() =>
      _copy(_kept.map((p) => p.toText()).join('\n\n'), 'all kept characters');

  List<Widget> _stepButtons() => [
    IconButton(
      tooltip: 'Previous roll',
      onPressed: _at > 0 ? () => _step(-1) : null,
      icon: const Icon(Icons.arrow_back),
    ),
    IconButton(
      tooltip: 'Next roll',
      onPressed: _at < _history.length - 1 ? () => _step(1) : null,
      icon: const Icon(Icons.arrow_forward),
    ),
  ];

  void _copyResult() => _copy(_result!.toText(), _result!.title);

  Widget _copyIcon() => IconButton(
    tooltip: 'Copy',
    onPressed: _copyResult,
    icon: const Icon(Icons.copy_outlined),
  );

  Widget _rollAgain() => FilledButton.icon(
    onPressed: () => _roll(_result!.roll),
    icon: const Icon(Icons.casino_outlined, size: 18),
    label: const Text('Roll again'),
  );

  Widget _header({bool short = false}) => LayoutBuilder(
    builder: (context, box) {
      final tight = short || box.maxWidth < 640;
      return Padding(
        padding: short
            ? const EdgeInsets.fromLTRB(16, 6, 16, 6)
            : const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _showKept ? 'Kept characters' : _result!.title,
                style: tight
                    ? AppText.title.copyWith(fontSize: 24)
                    : AppText.title,
              ),
            ),
            const SizedBox(width: 12),
            if (_showKept) ...[
              if (_kept.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: _copyKept,
                  icon: const Icon(Icons.copy_outlined, size: 17),
                  label: const Text('Copy all'),
                ),
            ] else ...[
              ..._stepButtons(),
              const SizedBox(width: 8),
              if (tight)
                _copyIcon()
              else
                OutlinedButton.icon(
                  onPressed: _copyResult,
                  icon: const Icon(Icons.copy_outlined, size: 17),
                  label: const Text('Copy'),
                ),
              const SizedBox(width: 8),
              _rollAgain(),
            ],
          ],
        ),
      );
    },
  );

  Widget _body(AppLayout layout) {
    final phone = layout == AppLayout.phone;
    if (_showKept) {
      return _kept.isEmpty
          ? _Message(
              'Nobody kept yet',
              phone
                  ? 'Roll some NPCs or hirelings, then tap Keep on the ones you want.'
                  : 'Roll some NPCs or hirelings, then click the bookmark on the ones you want.',
            )
          : _people(_kept);
    }
    return switch (_result?.value) {
      null => _Message(
        'What do you need?',
        '${phone ? 'Tap a button below' : 'Click a button on the left'} to roll. You can always step back to an earlier roll.',
      ),
      Forest f => ForestPage(f, key: ObjectKey(f)),
      Dungeon d => DungeonPage(d, key: ObjectKey(d)),
      final value => _people(value as List<Person>),
    };
  }

  Widget _people(List<Person> people) => PeoplePage(
    key: ObjectKey(people),
    people: people,
    isKept: _kept.contains,
    onKeep: _toggleKept,
    onCopy: (p) => _copy(p.toText(), p.name),
  );
}

class _Message extends StatelessWidget {
  const _Message(this.title, this.text);
  final String title, text;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: AppText.title),
            const SizedBox(height: 10),
            Text(text, style: AppText.lead, textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );
}

class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String label, tooltip;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Tooltip(
      message: tooltip,
      child: TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          alignment: Alignment.centerLeft,
          foregroundColor: Colors.white,
          backgroundColor: selected ? const Color(0xFF3A5A4C) : null,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          textStyle: const TextStyle(
            fontFamily: AppFonts.ui,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        icon: Icon(icon, size: 21),
        label: Text(label),
      ),
    ),
  );
}

/// One button in the phone layouts' bottom bar or side rail.
class _Tab extends StatelessWidget {
  const _Tab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: Colors.white,
      backgroundColor: selected ? const Color(0xFF3A5A4C) : null,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      minimumSize: const Size(48, 48),
      fixedSize: const Size.fromHeight(double.infinity),
      shape: const RoundedRectangleBorder(),
      textStyle: const TextStyle(
        fontFamily: AppFonts.ui,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 23),
          const SizedBox(height: 2),
          Text(label),
        ],
      ),
    ),
  );
}

/// Who wrote the text and the app, and the license they share.
class Credits extends StatelessWidget {
  const Credits({super.key, required this.color, this.size = 11.5});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(color: color, fontSize: size, height: 1.4);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Uses text from Cairn 2e by Yochai Gal, CC BY-SA 4.0. Not an official product.',
          style: style,
        ),
        const SizedBox(height: 8),
        Text(
          "This app was written by Claude, Anthropic's AI. The app and its text are licensed CC BY-SA 4.0.",
          style: style,
        ),
      ],
    );
  }
}

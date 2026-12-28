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
          width: 380,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sidebar(),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_showKept || _result != null) _header(),
              Expanded(child: _body()),
            ],
          ),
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
      const Text(
        'Uses text from Cairn 2e by Yochai Gal, CC BY-SA 4.0. Not an official product.',
        style: _creditStyle,
      ),
      const SizedBox(height: 8),
      const Text(
        "This app was written by Claude, Anthropic's AI. The app and its text are licensed CC BY-SA 4.0.",
        style: _creditStyle,
      ),
    ],
  );

  static const _creditStyle = TextStyle(
    color: Color(0xFFA9BBB1),
    fontSize: 11.5,
    height: 1.4,
  );

  Widget _header() {
    final result = _result;
    final title = _showKept ? 'Kept characters' : result!.title;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppText.title)),
          const SizedBox(width: 12),
          if (_showKept) ...[
            if (_kept.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => _copy(
                  _kept.map((p) => p.toText()).join('\n\n'),
                  'all kept characters',
                ),
                icon: const Icon(Icons.copy_outlined, size: 17),
                label: const Text('Copy all'),
              ),
          ] else ...[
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
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => _copy(result!.toText(), result.title),
              icon: const Icon(Icons.copy_outlined, size: 17),
              label: const Text('Copy'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => _roll(result!.roll),
              icon: const Icon(Icons.casino_outlined, size: 18),
              label: const Text('Roll again'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _body() {
    if (_showKept) {
      return _kept.isEmpty
          ? const _Message(
              'Nobody kept yet',
              'Roll some NPCs or hirelings, then click the bookmark on the ones you want.',
            )
          : _people(_kept);
    }
    return switch (_result?.value) {
      null => const _Message(
        'What do you need?',
        'Click a button on the left to roll. You can always step back to an earlier roll.',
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
    child: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: AppText.title),
          const SizedBox(height: 10),
          Text(text, style: AppText.lead, textAlign: TextAlign.center),
        ],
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

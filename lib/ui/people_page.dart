import 'package:flutter/material.dart';

import '../art/portrait.dart';
import '../gen/person.dart';
import 'theme.dart';

/// A set of characters to choose from, or the ones already kept.
class PeoplePage extends StatelessWidget {
  const PeoplePage({
    super.key,
    required this.people,
    required this.isKept,
    required this.onKeep,
    required this.onCopy,
  });

  final List<Person> people;
  final bool Function(Person) isKept;
  final ValueChanged<Person> onKeep;
  final ValueChanged<Person> onCopy;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 14.0;
      final columns = ((box.maxWidth - 48) / 440).floor().clamp(1, 3);
      final narrow = box.maxWidth < 480;
      final side = narrow ? 12.0 : 24.0;
      return ListView.separated(
        padding: EdgeInsets.fromLTRB(side, 0, side, 28),
        itemCount: (people.length / columns).ceil(),
        separatorBuilder: (_, _) => const SizedBox(height: gap),
        itemBuilder: (context, row) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var c = 0; c < columns; c++) ...[
                if (c > 0) const SizedBox(width: gap),
                Expanded(
                  child: row * columns + c < people.length
                      ? _card(people[row * columns + c], narrow, columns == 1)
                      : const SizedBox(),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );

  Widget _card(Person p, bool narrow, bool bigButtons) => PersonCard(
    person: p,
    narrow: narrow,
    bigButtons: bigButtons,
    kept: isKept(p),
    onKeep: () => onKeep(p),
    onCopy: () => onCopy(p),
  );
}

class PersonCard extends StatelessWidget {
  const PersonCard({
    super.key,
    required this.person,
    required this.kept,
    required this.onKeep,
    required this.onCopy,
    this.narrow = false,
    this.bigButtons = false,
  });

  final Person person;
  final bool kept;

  /// Puts the text under the sketch, for phones.
  final bool narrow;

  /// Finger-sized buttons, for phones and tablets.
  final bool bigButtons;
  final VoidCallback onKeep, onCopy;

  @override
  Widget build(BuildContext context) {
    final p = person;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: kept ? AppColors.accent : AppColors.rule,
          width: kept ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(kept ? 11 : 12),
        child: narrow
            ? _narrow(p)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sketch(p, 148),
                  const SizedBox(width: 14),
                  Expanded(
                    child: SelectionArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: _name(p)),
                              IconButton(
                                tooltip: 'Copy as text',
                                visualDensity: bigButtons
                                    ? VisualDensity.standard
                                    : VisualDensity.compact,
                                iconSize: 18,
                                onPressed: onCopy,
                                icon: const Icon(Icons.copy_outlined),
                              ),
                              IconButton(
                                tooltip: kept
                                    ? 'Remove from kept'
                                    : 'Keep ${p.name}',
                                visualDensity: bigButtons
                                    ? VisualDensity.standard
                                    : VisualDensity.compact,
                                iconSize: 21,
                                color: kept ? AppColors.accent : null,
                                onPressed: onKeep,
                                icon: Icon(
                                  kept ? Icons.bookmark : Icons.bookmark_border,
                                ),
                              ),
                            ],
                          ),
                          ..._stats(p),
                          ..._story(p),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _sketch(Person p, double width) => SizedBox(
    width: width,
    child: Semantics(
      label: 'Sketch of ${p.name}',
      image: true,
      child: Portrait(p.look, ink: AppColors.ink, paper: AppColors.card),
    ),
  );

  Widget _name(Person p) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: p.name, style: AppText.name),
        TextSpan(
          text: '  ${p.role}',
          style: AppText.body.copyWith(color: AppColors.muted),
        ),
      ],
    ),
  );

  List<Widget> _stats(Person p) => [
    if (p.rate != null)
      Text(
        '${p.rate} gp per day',
        style: AppText.label.copyWith(color: AppColors.accent),
      ),
    const SizedBox(height: 2),
    Text(p.stats, style: AppText.label),
    const SizedBox(height: 6),
  ];

  List<Widget> _story(Person p) => [
    for (final (label, value) in p.details) Fact(label, value),
    const SizedBox(height: 6),
    Text(p.hook, style: AppText.lead.copyWith(fontSize: 15.5, height: 1.35)),
  ];

  Widget _narrow(Person p) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _sketch(p, 112),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [_name(p), ..._stats(p)],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._story(p),
          ],
        ),
      ),
      const SizedBox(height: 4),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Tooltip(
            message: 'Copy as text',
            child: TextButton.icon(
              style: _bigButton,
              onPressed: onCopy,
              icon: const Icon(Icons.copy_outlined, size: 20),
              label: const Text('Copy'),
            ),
          ),
          Tooltip(
            message: kept ? 'Remove from kept' : 'Keep ${p.name}',
            child: TextButton.icon(
              style: _bigButton.copyWith(
                foregroundColor: kept
                    ? const WidgetStatePropertyAll(AppColors.accent)
                    : null,
              ),
              onPressed: onKeep,
              icon: Icon(
                kept ? Icons.bookmark : Icons.bookmark_border,
                size: 22,
              ),
              label: Text(kept ? 'Kept' : 'Keep'),
            ),
          ),
        ],
      ),
    ],
  );

  static final _bigButton = TextButton.styleFrom(
    minimumSize: const Size(88, 48),
  );
}

/// "Label: value" with the label emphasized.
class Fact extends StatelessWidget {
  const Fact(this.label, this.value, {super.key});
  final String label, value;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: AppText.body,
      children: [
        TextSpan(
          text: '$label: ',
          style: const TextStyle(color: AppColors.muted),
        ),
        TextSpan(text: value),
      ],
    ),
  );
}

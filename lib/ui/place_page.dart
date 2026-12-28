import 'dart:math';

import 'package:flutter/material.dart';

import '../art/maps.dart';
import '../data/monsters.dart';
import '../data/place_tables.dart';
import '../gen/dungeon.dart';
import '../gen/forest.dart';
import '../gen/place.dart';
import 'people_page.dart';
import 'theme.dart';

class ForestPage extends StatelessWidget {
  const ForestPage(this.forest, {super.key});
  final Forest forest;

  @override
  Widget build(BuildContext context) => _PlacePage(
    glance: forest.glance,
    theme: forest.theme,
    spots: forest.spots,
    mapLabel: 'Map of ${forest.name}',
    title: forest.name,
    painter: (selected, numbersOnly) =>
        ForestPainter(forest, selected, numbersOnly: numbersOnly),
    spotsHeading: 'Points of interest',
    encounters: forest.encounters,
    events: wildernessEvents,
    creatures: forest.creatures,
    underMap: [
      const Text('Trails', style: AppText.section),
      const SizedBox(height: 6),
      for (final (i, t) in forest.trails.indexed)
        _KeyLine(
          swatch: Container(height: 4, color: trailColor(i)),
          child: Fact(
            '${t.type}, ${t.marker.toLowerCase()}',
            t.points.map(forest.nodeName).join(', '),
          ),
        ),
      for (final l in forest.secretLinks) _SecretLine(l, forest.nodeName),
    ],
  );
}

class DungeonPage extends StatelessWidget {
  const DungeonPage(this.dungeon, {super.key});
  final Dungeon dungeon;

  @override
  Widget build(BuildContext context) => _PlacePage(
    glance: dungeon.glance,
    theme: dungeon.theme,
    spots: dungeon.rooms,
    mapLabel: 'Map of ${dungeon.name}',
    title: dungeon.name,
    painter: (selected, numbersOnly) =>
        DungeonPainter(dungeon, selected, numbersOnly: numbersOnly),
    spotsHeading: 'Rooms',
    encounters: dungeon.encounters,
    events: dungeonEvents,
    creatures: dungeon.creatures,
    underMap: [
      const Text('Passages', style: AppText.section),
      const SizedBox(height: 6),
      for (final l in dungeon.secretLinks) _SecretLine(l, dungeon.nodeName),
      const SizedBox(height: 18),
      const Text('Who lives here', style: AppText.section),
      const SizedBox(height: 6),
      for (final (a, b) in dungeon.denizens) Fact(a, b),
      for (final f in dungeon.factions) ...[
        const SizedBox(height: 8),
        Text(f.text, style: AppText.body),
        Text('Goal: ${f.goal}. Obstacle: ${f.obstacle}.', style: AppText.small),
      ],
    ],
  );
}

class _KeyLine extends StatelessWidget {
  const _KeyLine({required this.swatch, required this.child});
  final Widget swatch, child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 28, height: 20, child: Center(child: swatch)),
        const SizedBox(width: 10),
        Expanded(child: child),
      ],
    ),
  );
}

class _SecretLine extends StatelessWidget {
  const _SecretLine(this.link, this.nameOf);
  final PathLink link;
  final String Function(int) nameOf;

  @override
  Widget build(BuildContext context) {
    final hidden = link.kind == PathKind.hidden;
    return _KeyLine(
      swatch: hidden
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 3; i++)
                  Container(width: 6, height: 2, color: AppColors.ink),
              ],
            )
          : Stack(
              alignment: Alignment.center,
              children: [
                Container(height: 2, color: AppColors.ink),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Container(
                        width: 2,
                        height: 11,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        color: AppColors.ink,
                      ),
                  ],
                ),
              ],
            ),
      child: Fact(
        '${hidden ? 'Hidden' : 'Conditional'}, ${nameOf(link.a)} to ${nameOf(link.b)}',
        link.note,
      ),
    );
  }
}

typedef MapPainter = CustomPainter Function(int? selected, bool numbersOnly);

class _PlacePage extends StatefulWidget {
  const _PlacePage({
    required this.glance,
    required this.theme,
    required this.spots,
    required this.title,
    required this.mapLabel,
    required this.painter,
    required this.underMap,
    required this.spotsHeading,
    required this.encounters,
    required this.events,
    required this.creatures,
  });

  final List<(String, String)> glance;
  final String theme, title, mapLabel, spotsHeading;
  final List<Spot> spots;
  final MapPainter painter;
  final List<Widget> underMap;
  final List<String> encounters;
  final List<Entry> events;
  final List<Monster> creatures;

  @override
  State<_PlacePage> createState() => _PlacePageState();
}

class _PlacePageState extends State<_PlacePage> {
  int? _selected;
  late final List<GlobalKey> _keys = [
    for (final _ in widget.spots) GlobalKey(),
  ];

  void _select(int i, {bool reveal = false}) {
    setState(() => _selected = _selected == i && !reveal ? null : i);
    if (!reveal) return;
    Scrollable.ensureVisible(
      _keys[i].currentContext!,
      alignment: .15,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final overview = [
        _overview(),
        const SizedBox(height: 18),
        if (box.maxWidth < 600 || AppLayout.of(context) != AppLayout.wide)
          ..._smallMap(box)
        else
          _map(),
        const SizedBox(height: 18),
        ...widget.underMap,
      ];
      final details = [_spots(), const SizedBox(height: 22), _tables()];
      if (box.maxWidth < 860) {
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(_side(box), 0, _side(box), 28),
          child: _column([...overview, const SizedBox(height: 22), ...details]),
        );
      }
      // Side by side, so the map stays in view while reading the rooms.
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 11,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 14, 28),
              child: _column(overview),
            ),
          ),
          Expanded(
            flex: 9,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 0, 24, 28),
              child: _column(details),
            ),
          ),
        ],
      );
    },
  );

  Widget _column(List<Widget> children) => SelectionArea(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget _overview() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(widget.theme, style: AppText.lead),
      const SizedBox(height: 10),
      Wrap(
        spacing: 22,
        runSpacing: 2,
        children: [for (final (a, b) in widget.glance) Fact(a, b)],
      ),
    ],
  );

  double _side(BoxConstraints box) => box.maxWidth < 480 ? 16 : 24;

  /// A map that fits the screen, and a button that opens it full size.
  List<Widget> _smallMap(BoxConstraints box) {
    final width = min(
      box.maxWidth - 2 * _side(box),
      max(240.0, (box.maxHeight - 16) * mapSize.aspectRatio),
    );
    return [
      Center(
        child: SizedBox(
          width: width,
          child: _map(numbersOnly: width < 500),
        ),
      ),
      Center(
        child: TextButton.icon(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: _openMap,
          icon: const Icon(Icons.zoom_out_map, size: 20),
          label: const Text('Open large map'),
        ),
      ),
    ];
  }

  Future<void> _openMap() async {
    final i = await showDialog<int>(
      context: context,
      builder: (_) => _BigMap(
        title: widget.title,
        label: widget.mapLabel,
        spots: widget.spots,
        painter: widget.painter(_selected, false),
        start: _selected ?? 0,
      ),
    );
    if (i != null && mounted) _select(i, reveal: true);
  }

  Widget _map({bool numbersOnly = false}) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.map,
      border: Border.all(color: AppColors.rule),
      borderRadius: BorderRadius.circular(6),
    ),
    child: MapView(
      painter: widget.painter(_selected, numbersOnly),
      spots: widget.spots,
      label: widget.mapLabel,
      onTap: (i) => _select(i, reveal: true),
    ),
  );

  Widget _spots() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(widget.spotsHeading, style: AppText.section),
      const SizedBox(height: 6),
      for (final (i, s) in widget.spots.indexed)
        GestureDetector(
          key: _keys[i],
          behavior: HitTestBehavior.opaque,
          onTap: () => _select(i),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
            decoration: BoxDecoration(
              color: i == _selected ? AppColors.card : null,
              border: const Border(top: BorderSide(color: AppColors.rule)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 32,
                  child: Text(
                    '${s.number}',
                    style: AppText.name.copyWith(
                      color: i == _selected ? AppColors.accent : AppColors.ink,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: s.title,
                              style: AppText.label.copyWith(fontSize: 15.5),
                            ),
                            if (s.tag.isNotEmpty)
                              TextSpan(
                                text: '  ${s.tag}',
                                style: AppText.small,
                              ),
                          ],
                        ),
                      ),
                      Text('${s.kind.label}: ${s.rolls}', style: AppText.small),
                      const SizedBox(height: 2),
                      Text(s.text, style: AppText.body),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _tables() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Events (d6)', style: AppText.section),
      const SizedBox(height: 6),
      for (final (i, e) in widget.events.indexed)
        _numbered(i, Fact(e.$1, e.$2)),
      const SizedBox(height: 22),
      const Text('Encounters (d6)', style: AppText.section),
      const SizedBox(height: 6),
      for (final (i, e) in widget.encounters.indexed)
        _numbered(i, Text(e, style: AppText.body)),
      const SizedBox(height: 22),
      const Text('Creatures', style: AppText.section),
      for (final m in widget.creatures) ...[
        const SizedBox(height: 10),
        Text(m.name, style: AppText.label.copyWith(fontSize: 15)),
        Text(m.stats, style: AppText.body),
        Text(m.note, style: AppText.small),
      ],
    ],
  );

  Widget _numbered(int i, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 24, child: Text('${i + 1}', style: AppText.label)),
        Expanded(child: child),
      ],
    ),
  );
}

/// The whole screen as a map, to drag and zoom. Closes with the tapped spot.
class _BigMap extends StatefulWidget {
  const _BigMap({
    required this.title,
    required this.label,
    required this.spots,
    required this.painter,
    required this.start,
  });

  final String title, label;
  final List<Spot> spots;
  final CustomPainter painter;

  /// The spot to show first.
  final int start;

  @override
  State<_BigMap> createState() => _BigMapState();
}

class _BigMapState extends State<_BigMap> {
  final _view = TransformationController();
  Size? _shownIn;

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  void _moveTo(double scale, Offset topLeft, Size view, Size map) {
    double fit(double at, double view, double map) =>
        map <= view ? (view - map) / 2 : at.clamp(view - map, 0.0);
    _view.value = Matrix4.diagonal3Values(scale, scale, scale)
      ..setTranslationRaw(
        fit(topLeft.dx, view.width, map.width * scale),
        fit(topLeft.dy, view.height, map.height * scale),
        0,
      );
  }

  void _zoom(double by, double least, Size view, Size map) {
    final old = _view.value.getMaxScaleOnAxis();
    final scale = (old * by).clamp(least, 4.0);
    final middle = view.center(Offset.zero);
    final t = _view.value.getTranslation();
    _moveTo(
      scale,
      middle - (middle - Offset(t.x, t.y)) * (scale / old),
      view,
      map,
    );
  }

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    backgroundColor: AppColors.map,
    child: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final view = Size(box.maxWidth, max(80, box.maxHeight - 56));
          // Fill the height, so names are readable from the start.
          final width = max(view.width, view.height * mapSize.aspectRatio);
          final map = Size(width, width / mapSize.aspectRatio);
          final least = min(view.width / map.width, view.height / map.height);
          if (_shownIn != view) {
            _shownIn = view;
            final at = widget.spots[widget.start].at * (width / mapSize.width);
            _moveTo(1, view.center(Offset.zero) - at, view, map);
          }
          return Column(
            children: [
              SizedBox(
                height: 56,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Close map',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 2,
                        style: AppText.section,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Zoom out',
                      onPressed: () => _zoom(1 / 1.5, least, view, map),
                      icon: const Icon(Icons.zoom_out),
                    ),
                    IconButton(
                      tooltip: 'Zoom in',
                      onPressed: () => _zoom(1.5, least, view, map),
                      icon: const Icon(Icons.zoom_in),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ClipRect(
                  child: InteractiveViewer(
                    transformationController: _view,
                    constrained: false,
                    minScale: least,
                    maxScale: 4,
                    boundaryMargin: EdgeInsets.symmetric(
                      vertical: view.height / 2,
                    ),
                    child: SizedBox.fromSize(
                      size: map,
                      child: MapView(
                        painter: widget.painter,
                        spots: widget.spots,
                        label: widget.label,
                        onTap: (i) => Navigator.pop(context, i),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

import 'dart:convert';
import 'dart:io';

/// Packs a Flutter web build into one HTML file that runs when opened from
/// disk, with no web server.
///
///     flutter build web --wasm --release --no-web-resources-cdn
///     dart run tool/pack_web.dart build/web "Cairn Tables.html"
///
/// Add --chromium for a file a third of the size that runs only in Chrome,
/// Edge and other Chromium browsers.
void main(List<String> args) {
  final slim = args.contains('--chromium');
  final [from, to] = args.where((a) => a != '--chromium').toList();
  final root = Directory(from).absolute.path.replaceAll(r'\', '/');

  // Everything the loader can ask for: the WebAssembly build, and the
  // JavaScript build for browsers that Flutter does not run it on.
  final parts = {
    'main.dart.wasm', 'main.dart.mjs', 'version.json', //
    'canvaskit/skwasm.js', 'canvaskit/skwasm.wasm',
    if (!slim) ...{
      'main.dart.js', //
      'canvaskit/skwasm_heavy.js', 'canvaskit/skwasm_heavy.wasm',
      'canvaskit/canvaskit.js', 'canvaskit/canvaskit.wasm',
      'canvaskit/chromium/canvaskit.js', 'canvaskit/chromium/canvaskit.wasm',
    },
  };
  bool wanted(String p) =>
      p.startsWith('assets/') && !p.endsWith('NOTICES') || parts.contains(p);

  final gzip = GZipCodec(level: 9);
  final blobs = StringBuffer();
  for (final f in Directory(from).listSync(recursive: true).whereType<File>()) {
    final path = f.absolute.path
        .replaceAll(r'\', '/')
        .substring(root.length + 1);
    if (!wanted(path)) continue;
    final data = base64Encode(gzip.encode(f.readAsBytesSync()));
    blobs.writeln('<script type="text/plain" data-file="$path">$data</script>');
  }

  // Send the loader's imports and script tags to the packed files.
  var boot = File('$from/flutter_bootstrap.js').readAsStringSync();
  boot = boot.substring(0, boot.lastIndexOf('_flutter.loader.load('));
  boot = boot.replaceAll(
    RegExp(r'^//# sourceMappingURL.*$', multiLine: true),
    '',
  );
  String swap(String s, Pattern a, String Function(Match) b, int times) {
    final found = a.allMatches(s).length;
    if (found != times) {
      throw StateError(
        'Flutter\'s loader has changed: $a found $found times, '
        'expected $times. Update tool/pack_web.dart.',
      );
    }
    return s.replaceAllMapped(a, b);
  }

  boot = swap(
    boot,
    RegExp(r'await import\((\w)\)'),
    (m) => 'await packed.load(${m[1]})',
    3,
  );
  boot = swap(boot, 't.src=r,t', (_) => 't.src=packed.url(r),t', 1);

  if (slim) {
    // With no JavaScript build packed, other browsers get the message below.
    boot +=
        "\n_flutter.buildConfig.builds = _flutter.buildConfig.builds"
        ".filter(b => b.compileTarget === 'dart2wasm');\n";
  }
  final browsers = slim ? 'Chrome or Edge' : 'Chrome, Edge or Firefox';

  File(to).writeAsStringSync('''
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Cairn Tables</title>
<style>
  body { margin: 0; background: #E9EDE8; color: #1D2622; }
  #wait { position: fixed; inset: 0; display: grid; place-items: center;
          font: 18px Georgia, serif; padding: 24px; text-align: center; }
</style>
</head>
<body>
<div id="wait" role="status">Opening Cairn Tables&hellip;</div>
$blobs<script>
const packed = (() => {
  const types = { js: 'text/javascript', mjs: 'text/javascript',
                  wasm: 'application/wasm', json: 'application/json' };
  const nodes = new Map([...document.querySelectorAll('script[data-file]')]
      .map(n => [n.dataset.file, n]));
  const names = [...nodes.keys()].sort((a, b) => b.length - a.length);
  const urls = {};
  const find = u => {
    const path = decodeURIComponent(String(u).split(/[?#]/)[0]);
    return names.find(n => path === n || path.endsWith('/' + n));
  };
  const type = n => types[n.split('.').pop()] || 'application/octet-stream';
  const open = async n => {
    const raw = atob(nodes.get(n).textContent);
    const bytes = Uint8Array.from(raw, c => c.charCodeAt(0));
    const stream = new Blob([bytes]).stream()
        .pipeThrough(new DecompressionStream('gzip'));
    return new Response(stream).arrayBuffer();
  };
  const realFetch = window.fetch.bind(window);
  window.fetch = async (input, init) => {
    const n = find(input instanceof Request ? input.url : input);
    if (!n) return realFetch(input, init);
    return new Response(await open(n), { headers: { 'Content-Type': type(n) } });
  };
  return {
    // Scripts are unpacked first, because a script tag needs its address at once.
    ready: () => Promise.all(names.filter(n => /\\.m?js\$/.test(n)).map(async n => {
      urls[n] = URL.createObjectURL(new Blob([await open(n)], { type: type(n) }));
    })),
    url: u => urls[find(u)] || u,
    load: u => import(urls[find(u)] || String(u)),
  };
})();
</script>
<script>
$boot</script>
<script>
const fail = e => {
  console.error(e);
  const w = document.getElementById('wait');
  if (w) w.textContent = 'This browser could not open Cairn Tables. Try a current version of $browsers.';
};
addEventListener('flutter-first-frame', () => document.getElementById('wait')?.remove());
packed.ready().then(() => _flutter.loader.load({
  config: { suppressMultithreadingWarning: true },
  onEntrypointLoaded: async init => {
    try { await (await init.initializeEngine({ suppressMultithreadingWarning: true })).runApp(); }
    catch (e) { fail(e); }
  },
})).catch(fail);
</script>
</body>
</html>
''');
  final mb = File(to).lengthSync() / (1024 * 1024);
  stdout.writeln('$to: ${mb.toStringAsFixed(1)} MB');
}

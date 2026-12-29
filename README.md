# Cairn Tables

DISCLAIMER:  Although this uses the cairn 2e rules and tables from the online website https://cairnrpg.com/second-edition/ it was completely made with Claude code.  I want this fact to be front and center because I know there are some negative views on AI in creative rolls.  I personally thought this was an ok use because it's literally just rolling on tables as directed in the rules.  It should also be said that I am not a programmer I am learning but I did not have any input in this other than prompting Claude.  The line art for the characters were also generated.  I just wanted a quick look at what a character could be.  If I get complaints I can take them away.  I in no way want to offend any artist or programmer or game designer, anyone.  I just thought this would be useful and made it public. 
_______________________________________________________________________________________________________________________________________________________________________________________________________________

A Windows and web app that rolls NPCs, hirelings, forests and dungeons for
Cairn 2nd Edition. It works offline.

The easiest way to use it is on the web: https://drytoa5t.github.io/cairn-tables/

To use it offline, download `Cairn Tables.html` and open it in Chrome, Edge or
Firefox.

## Build and run

Needs Flutter and Visual Studio (or its Build Tools) with the "Desktop
development with C++" workload.

    flutter run -d windows
    flutter build windows --release

The finished app is the whole folder `build\windows\x64\runner\Release`. Keep
the files in it together. Start `cairn_tables.exe`.

## Web version

    flutter build web --wasm --release --no-web-resources-cdn
    dart run tool/pack_web.dart build/web "Cairn Tables.html"

The first command makes a WebAssembly build for a web server. The second packs
it into one HTML file that opens straight from disk and works offline. Add
`--chromium` for a much smaller file that runs only in Chrome and Edge. Run them
from a short folder path such as `C:\dev\cairn_tables`: the WebAssembly
compiler fails when the full path is longer than Windows' 260-character limit.

## Where things are

- `lib/data`: every table. Edit these to change what can be rolled.
- `lib/gen`: the generators, including map layout.
- `lib/art`: the character sketches and maps.
- `lib/ui`, `lib/main.dart`: the screens.
- `test`: run with `flutter test`. After changing how something looks, run
  `flutter test --update-goldens` and check the pictures in `test/renders`.

Kept characters are saved in `%APPDATA%\Cairn Tables\kept.json` on Windows, and
in the browser's own storage on the web.

## Rolled and invented

Table results come from the Cairn 2e Player's Guide and Warden's Guide.
Descriptions of those results, NPC gear and hooks, hireling skills and reasons
for hire, and the notes on hidden and conditional paths are original.

## Credits

Table text is from Cairn 2nd Edition by Yochai Gal (https://cairnrpg.com),
licensed CC BY-SA 4.0. It has been shortened and adapted.

The app was written by Claude, Anthropic's AI, at the request of the
repository's owner. This is not an official Cairn or Anthropic product, and
neither Yochai Gal nor Anthropic endorses it.

## License

The app and its text are licensed under the Creative Commons
Attribution-ShareAlike 4.0 International license (CC BY-SA 4.0), the same
license as the Cairn text. See `LICENSE` or
https://creativecommons.org/licenses/by-sa/4.0/. If you share this app or a
changed version, keep the credits above and use the same license.

These parts keep their own licenses:

- Roboto: Apache License 2.0, see `fonts/Roboto-LICENSE.txt`.
- Noto Serif: SIL Open Font License 1.1, see `fonts/NotoSerif-OFL.txt`.
- Flutter, which is built into `Cairn Tables.html`: BSD 3-Clause, see
  https://github.com/flutter/flutter/blob/master/LICENSE.

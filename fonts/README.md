# Fonts

Tabula ships its two typefaces, so a program built on it looks the same on
every machine, a fresh one or a copy on a USB drive included. Each is under
the SIL Open Font License 1.1 (its `OFL.txt` beside it), which lets them be
bundled with software under any licence; neither declares a Reserved Font
Name. The files are the projects' own static builds, unchanged.

<table>
<thead>
<tr><th>Typeface</th><th>Used for</th><th>From</th></tr>
</thead>
<tbody>
<tr><td>Public Sans 2.001 (Regular, Italic, Bold, Bold Italic)</td><td>everything: the default face</td><td><a href="https://github.com/uswds/public-sans">uswds/public-sans</a>, the U.S. Web Design System's typeface</td></tr>
<tr><td>Roboto Mono (Regular, Italic, Bold, Bold Italic)</td><td>code: spans, blocks and the editor's source</td><td><a href="https://github.com/googlefonts/RobotoMono">googlefonts/RobotoMono</a>, the code face USWDS pairs with Public Sans</td></tr>
</tbody>
</table>

Public Sans: Copyright 2015 The Public Sans Project Authors.
Roboto Mono: Copyright 2015 The Roboto Mono Project Authors.

`Tabula.Fonts` adds this folder to fontconfig's fonts before it looks a
name up. It is found from the program's own place: `fonts/` beside the
program, `../fonts`, `../../tabula/fonts` (a program in a sibling
repository's `bin/`) or `../../../tabula/fonts` (one a folder deeper, as
Eternity's `chat/bin/`), unless `TABULA_FONTS` names it. When it is not
found, fontconfig's nearest installed font is used.

# Tabula

A graphical user-interface library in Ada 2022, the companion of
[Fenestra](https://github.com/Encephalon-Systems/fenestra), which draws on a
terminal. *Tabula* is Latin for a board, a writing tablet or a public notice.

![The demo](screen.png)

Immediate mode, as in Fenestra: each frame, widgets draw into a `Canvas` of
pixels, and the window shows it. Widgets keep nothing between frames. Only
`Tabula.Windows` needs a display, so any screen can be drawn and tested
without one. The look is institutional: navy bars, square slate borders, small
capitals for labels, and colour only where it means something.

| Package | What it does |
|---|---|
| `Tabula` | colours, the `Institutional` theme, WCAG contrast |
| `Tabula.Canvases` | the pixels: fill, frame, blend, a clip, saving a PPM |
| `Tabula.Fonts` | text by FreeType; fonts found by name through fontconfig, Tabula's own first |
| `Tabula.Texts` | wrapping and shortening by measured width |
| `Tabula.Widgets` | `Bar`, `Panel`, `Paragraph`, `Field`, `Button`, `Meter`, `Scrollbar`, `List`, `Transcript` |
| `Tabula.Windows` | an SDL3 window: showing a canvas, keys, text, pointer, clipboard |

Rectangles, splitting an area, UTF-8 and the one-line editor are Fenestra's.

## Build and test

It needs Fenestra checked out beside it (`../fenestra`) and the system's SDL3,
FreeType and fontconfig. No C code: the three are called through
`Interfaces.C`. The structures read from them are laid out for 64-bit Linux.

```sh
gprbuild -P tabula.gpr
./bin/test_tabula              # no display needed; with a folder, saves pictures there
./bin/conversation_demo        # the example
```

## Limits

- Tested on Linux with Wayland only.
- Text is drawn left to right, one character at a time: no kerning, no
  ligatures, no right-to-left or combining scripts.
- An input method can enter text, but what it is composing is not shown.
- Nothing is told to screen readers.
- A `Transcript` wraps all its text at every draw.

## Fonts

Tabula ships its typefaces in `fonts/`, so a program looks the same on
every machine: **Public Sans**, the U.S. Web Design System's typeface, for
everything (`Tabula.Fonts.Default_Family`), and **Roboto Mono**, the code
face USWDS pairs with it (`Code_Family`). Both are under the SIL Open Font
License 1.1; see [fonts/README.md](fonts/README.md) for where they came
from and how a program finds them.

## Licence

MIT. See [LICENSE](LICENSE). The fonts in `fonts/` are under the SIL Open
Font License 1.1, each with its `OFL.txt`.

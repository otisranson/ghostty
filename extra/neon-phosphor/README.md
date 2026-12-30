# Neon Phosphor

Cyberpunk neon on a 1970s CRT: pale mint text on a violet-black tube,
with a curved-glass bloom shader.

The bash prompt, `ls` colours and apt colours that go with it are in their own repo:
[otisranson/neo-ai-xfce](https://github.com/otisranson/neo-ai-xfce).

## Files and where they go

| File | Install to | What it is |
| --- | --- | --- |
| `config.ghostty`, `ghostty.css`, `shaders/` | `~/.config/ghostty/` | Ghostty theme: palette, CRT shader with pulsing selection halo, 85% opacity, slim title bar |
| `ghostty-fork/output-delay.ghostty` | `~/.config/ghostty-fork/` | **Fork only** (`feature/output-delay` build). Skip it on stock Ghostty |
| `ghostty-tray/` | `~/.local/bin/` + `~/.config/autostart/` | Optional XFCE tray helper: minimised Ghostty windows go to the tray |
| `tray-icons/build.py` | — | Optional generator for full-colour tray icons |

## Quick install

```sh
mkdir -p ~/.config/ghostty
cp -r config.ghostty ghostty.css shaders ~/.config/ghostty/

# Fork build only:
mkdir -p ~/.config/ghostty-fork && cp ghostty-fork/output-delay.ghostty ~/.config/ghostty-fork/
```

Reload Ghostty with Ctrl+Shift+,.

## Notes

- **Portable:** the `~/.config/ghostty/` folder works on stock Ghostty as is. The
  fork-only `output-delay` setting is loaded with `config-file = ?...`, and the
  `?` makes Ghostty skip it silently when the file is missing.
- **Ghostty 1.2+** is needed for the `config.ghostty` filename. Older versions read `config`.
- **Font:** IBM Plex Mono (`sudo apt install fonts-ibm-plex`), with DejaVu Sans Mono as the fallback.
- **Linux/GTK only:** the `gtk-*` options and `ghostty.css`. Everything else works on any platform.
- **Blue is peach:** palette slots 3 and 4 are the peach-orange accent `#ff9c5f`, and
  bright 11 and 12 are `#ffbd94`, so apps that use ANSI yellow or blue (e.g. Claude Code's
  `dark-ansi` theme) show peach. neo-ai-xfce's README lists the other places this accent is set.
- **Bold text** uses lavender `#cba6e3` (`bold-color`), Claude Code's bold text included.
- **Palette 214 is pale yellow** (`#fff1a8`). The `ls` directory colour in neo-ai-xfce
  uses this slot.
- **Opacity:** `background-opacity` in `config.ghostty`, the alpha in
  `ghostty.css` and `BG_ALPHA` in `shaders/crt.glsl` are linked. Change all three together.
- **Selection halo:** selected text keeps its colours on the plain see-through
  background, with a soft green glow pulsing around it. The shader finds the
  selection by a marker colour, `selection-background = #0c3a1a`, so nothing
  else may use that colour. The highlighted option in menus gets a cyan pulse
  the same way, keyed to `#00eef8` (the `suggestion` colour in the Claude Code
  theme in neo-ai-xfce). The pulse needs `custom-shader-animation = true`, so
  Ghostty redraws every frame while the window has focus.

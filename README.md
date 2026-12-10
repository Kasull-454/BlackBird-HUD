# BlackBird HUD

> [!WARNING]
> **AI slop, for personal use.** Almost all of the code was written by an AI model, following my
> directions. The widget is made for my PC (Fedora atomic, KDE Plasma 6) and comes with no
> guarantees: no support, no roadmap, it may change or disappear. If you use it, you do so at your
> own risk.

A quick-settings popup for KDE Plasma 6, drawn entirely with **your Plasma style**.

BlackBird HUD is the popup-only fork of SiC Control Center: no side bar, no custom tabs, and the sizes of Laetum Control Center. It has its own id (`org.moissanite.blackbird.hud`) and its own settings, so it can be installed next to SiC Control Center.

It is built on [Laetum Control Center](https://github.com/PcmciaKai/Laetum-Control-Center) by pcmciakai (layout, tiles, pages, Plasma backends) and takes from [Kontrol Center](https://github.com/ItsNotMeBro87/plasma6-kontrol-center) by ItsNotMeBro87 the idea of tiles of different sizes and of any number of custom buttons.

## Inspired by

BlackBird HUD is put together from these projects; all credit for their ideas and code goes to their authors.

| Project | Author | What comes from it | License |
| --- | --- | --- | --- |
| [Laetum Control Center](https://github.com/PcmciaKai/Laetum-Control-Center) | pcmciakai | The base: layout, tiles, pages, Plasma backends, sizes | GPL-3.0-or-later |
| [Kontrol Center](https://github.com/ItsNotMeBro87/plasma6-kontrol-center) | ItsNotMeBro87 | Tiles of different widths, custom tiles | GPL-3.0-or-later |
| SiC Control Center | me | The parent widget this is the popup-only fork of | GPL-3.0-or-later |
| [KDE Material You Colors](https://github.com/luisbocanegra/kde-material-you-colors) (Matugen fork) | Luis Bocanegra | The Matugen page and tile | GPL-3.0 |
| [Modern Weather](https://github.com/duynguyenvp/kde-modern-weather) | duynguyenvp | The weather banner and page, Meteocons icons | GPL-3.0-or-later (icons MIT) |
| [KStats](https://github.com/oowl/kstats) | Jun Ouyang | The Performance tab | MIT |
| Battery & Power Graph (KDE Store) | Johnny | The Power Mode page | GPL-3.0 |
| Tailscale widget (`org.scelles.tailscale`) | Sébastien Celles | The Tailscale tile and page | MIT |

## What is different from Laetum Control Center

- **Panel button:** network, volume, battery, media and notification indicators, as in Laetum Control Center; when all are hidden, one icon (a gear by default, any icon in the settings).
- **Plasma style only.** No hand-drawn colours or shapes: every part comes from the active Plasma style's SVGs and colours, so it changes with it like the built-in applets do.
  | Part | Plasma style element |
  | --- | --- |
  | Tiles | `widgets/button` (a real Plasma button: normal, hover, focus, pressed while on) |
  | Header | `widgets/plasmoidheading` (`PlasmoidHeading`) |
  | Tabs | `widgets/tabbar` (`TabBar` / `TabButton`) |
  | Sliders | `widgets/slider` |
  | Progress bars | `widgets/bar_meter_horizontal` (`ProgressBar`) |
  | Cards (media, devices, print queue, notifications) | `widgets/frame` |
  | Rows on the pages (Wi-Fi, Bluetooth, audio, clipboard, …) | `widgets/viewitem` (`Highlight`) |
  | Accent | the style's highlight colour (`Kirigami.Theme.highlightColor`) |
- **Tile widths.** Each tile can take a whole row, half, a third or a quarter of it (1, 2, 3 or 4 per row), or follow the default width. All tiles have the same height. Full-row tiles show icon and text side by side; quarter tiles show icon and name (the state is in the tooltip). Tiles wrap to the next row when they don't fit.
- **Any number of custom tiles**, each with its name, icon, ON, OFF and status commands.
- **Look of a tile that is on:** pressed, like any Plasma button (default), or filled with the highlight colour.
- **Header:** your picture and name, then (if chosen) a battery icon with two lines of text, a CPU or GPU ring, or CPU and RAM on one line and GPU and VRAM on the next as text; on the right, this widget's settings and Keep Open, as in the system tray.
- **Performance tab:** [KStats](https://github.com/oowl/kstats) as a whole after Notifications.
- **Matugen tile:** pauses and resumes KDE Matugen Colors; its › opens all of its settings.
- **Dark Mode tile:** with KDE Matugen Colors installed, switches its light and dark mode, so the colours, icons and Plasma style are the ones chosen for each on the Matugen page (applied by the tile itself while Matugen is paused). Without it, it switches the default global themes, or the colour scheme, Plasma style and icons it remembers.
- **Weather banner:** above the tiles and as tall as one, the weather now from [Modern Weather](https://github.com/duynguyenvp/kde-modern-weather) by duynguyenvp (GPL-3.0-or-later, see `contents/ui/weather/LICENSE.weather`; Meteocons icons, MIT). A click opens the hourly forecast, the details and the 7 days, with the location menu and refresh. The forecast comes from Open-Meteo; the location is a saved one, or the system location from GeoClue2, or from the IP address (geojs.io) when that fails. Locations and units are in the two Weather pages of the settings; General → Show turns the banner off.
- **Power Mode tile:** its › opens [Battery & Power Graph](https://store.kde.org/) by Johnny (GPL-3.0, see `contents/ui/powergraph/LICENSE.powergraph`): power, battery and temperature graphs, profiles and battery stats. It polls every 2 seconds while the tile is shown.
- **Right click** on a tile opens its details, like the › button.
- **Matugen page:** all the settings of [KDE Matugen Colors](https://github.com/luisbocanegra/kde-material-you-colors) by Luis Bocanegra, in its Matugen fork (GPL-3.0, see `contents/ui/matugen/LICENSE.matugen`). It needs the `kde-matugen-colors` service; without it the Matugen tile is hidden. Unlike the original widget, it only saves when you use a control. (As this part is GPL-3.0, so is BlackBird HUD as a whole when distributed with it.)
- **Tailscale tile and page:** based on the Tailscale widget (`org.scelles.tailscale`) by Sébastien Celles (MIT, see `contents/ui/LICENSE.tailscale`). The tile connects and disconnects; › lists the tailnet's devices, online ones first, with a search. A click copies a device's address. The password is only asked for if your user isn't Tailscale's operator (`sudo tailscale set --operator=$USER`). Status checks only run while BlackBird HUD is open.
- **System tray sync (optional):** turns off the system tray entries that BlackBird HUD's controls replace, and turns them back on when the control or the option is switched off. Entries you turned off yourself are left alone. Notifications and Clipboard are never turned off: they show the notification popups and run Klipper.

Everything else (Wi-Fi, Bluetooth, sound, Night Light, VPN, KDE Connect, clipboard, colour picker and hotspot pages, the notifications tab, the media, devices and print queue cards, the battery / CPU / GPU header, the size of the popup and of the tiles) works as in Laetum Control Center; see its README for the requirements of each part.

## Install

```bash
kpackagetool6 -t Plasma/Applet -i BlackBird-HUD
```

To update: `kpackagetool6 -t Plasma/Applet -u BlackBird-HUD`, then `plasmashell --replace &` (Plasma caches QML).

Right-click the panel → **Add Widgets…** → **BlackBird HUD**.

## Settings

| Page | Setting | What it does |
| --- | --- | --- |
| General | Panel icon | The icon in the panel (a gear by default) |
| General | Show, Tabs, Header | As in Laetum Control Center |
| Tiles | Default tile width | 4, 3, 2 or 1 tiles per row |
| Tiles | Tiles that are on | Pressed Plasma button, or filled with the highlight colour |
| Tiles | Tiles | Which tiles appear, their order and each one's width (Default, ¼, ⅓, ½ or full row) |
| Tiles | Add Custom Tile | A new tile that runs your own commands; ✎ edits it, 🗑 deletes it |
| Tiles | Tailscale | How often to check, whether to list offline devices, and a demo with made-up devices |
| System Tray | Turn off the entries… | The sync, and which entries it may turn off |

Before removing the widget, turn the system tray sync off so the entries come back.

What the system tray sync turned off is stored in `~/.config/blackbird-hudrc`.

### Custom tiles

- **ON and OFF command:** the tile is a toggle.
- **Only an ON command:** the tile is a button that runs it on every click.
- **Status command (optional):** exit code 0 means on, so the tile shows the real state. Without one, it remembers the last state you set.

Commands run with `sh`. Commands that keep running should be started with something that returns (`systemctl --user start`, `setsid -f`).

> **Security note:** the commands run as you, with your permissions. Only use commands you understand and trust.

Settings are stored as: `tiles` (`id` or `id:N`, N = tiles per row), `tilesPerRow`, `activeTileStyle`, `customTiles` (JSON) and `customTilesOn`.

## License

GPL-3.0-or-later, like Laetum Control Center and Kontrol Center. See [LICENSE](LICENSE).

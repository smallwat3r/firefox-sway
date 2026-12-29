# firefox-wm

Minimal Firefox setup for tiling window managers, such as sway on
Linux or AeroSpace on macOS.

A tab bar duplicates what a tiling window manager already does. This
setup removes it and opens every page in its own window, so that the
window manager handles layout, stacking and switching. What is left
of the UI is the URL bar and a few buttons.

![Firefox with only a slim URL bar](images/firefox.png)

It works best with few windows open at a time, using the launchers to
get back to a page from the history or bookmarks instead of keeping it
open.

## What you get

- **No tab bar or bookmarks bar**, and a slim URL bar
  (`chrome/userChrome.css`)
- **Windows instead of tabs**, through Firefox preferences (`user.js`)
  and a small extension, Tabs to Windows, which moves any remaining
  new tab to its own window
- **A private window button** in the toolbar, as the menu is hidden
- **Launchers** for history, bookmarks and search, based on fzf
- **One monospace font** on every site, MonacoB, or the default one of
  Firefox when it is not installed (`chrome/userContent.css`), except
  on the [sites you exclude](#fonts)

## Requirements

- Firefox, started at least once so that a profile exists
- `make` and `bash`
- `fzf` for the launchers, with `sqlite3` for history and bookmarks
  and `python3` for search
- An [AMO](https://addons.mozilla.org/developers/) account and
  [`web-ext`](https://github.com/mozilla/web-ext) to sign the extension

## Install

This is a personal setup. **Back up your Firefox profile first**, any
`user.js`, `userChrome.css` and `userContent.css` in it are replaced.

```
make install
```

Then restart Firefox. This links the configuration into your default
profile and the launchers into `~/.local/bin`, which has to be in your
`PATH`. As these are links, keep the repository where it is. Changes to
it apply the next time Firefox starts, except for `userContent.css`,
which is a copy: run `make install` again after changing it.

### Fonts

The sites in `FONT_EXCLUDE`, at the top of the `Makefile`, keep their
own fonts, and so do their subdomains. Add yours to the list, or set it
in your environment to replace the list:

```
FONT_EXCLUDE="example.com example.org" make install
```

### Extension

Firefox only installs signed extensions, and this one is not listed
publicly, so you need to sign it with your own AMO account.

1. An extension ID belongs to a single AMO account. Unless you own this
   one, set a new ID in `extensions/tabs-to-windows/manifest.json` and as
   `EXT_ID` in the `Makefile`.
2. Generate API keys on AMO and sign the extension:

   ```
   export WEB_EXT_API_KEY=...
   export WEB_EXT_API_SECRET=...
   make sign
   ```

3. Set `AMO_SLUG` in the `Makefile` to the slug AMO gave your extension.
4. Run `make install` with the same keys set, it downloads the signed
   extension into your profile. Restart Firefox.

After a change to the extension, raise its version and repeat steps 2
and 4.

The private window button is greyed out until you allow the extension
in private windows: open `about:addons`, select Tabs to Windows and set
"Run in Private Windows" to Allow. The extension then handles tabs in
private windows too.

## Launchers

| Command | What it does |
| --- | --- |
| `ff-launcher-history` | Find a visited page by URL or title |
| `ff-launcher-bookmarks` | Find a bookmark by folder or title |
| `ff-launcher-search` | Search DuckDuckGo, or open an address |

They run in any terminal: Enter opens the selection in a new window,
Escape closes the launcher. To get them as popups, see
[sway](#sway) or [macOS](#macos).

**History**

![History launcher, filtered on "sway"](images/history.png)

**Bookmarks**

![Bookmarks launcher, filtered on "docs"](images/bookmark.png)

**Search**

![Search launcher prompt](images/search.png)

The search launcher opens domains, `localhost` and IP addresses
directly, with or without a port. Names that look like files, such as
`node.js` or `readme.md`, are searched. Add a slash, as in
`example.md/`, to open one as a site.

### sway

Create a [foot](https://codeberg.org/dnkl/foot) configuration for the
popup:

```ini
# ~/.config/foot/launcher.ini
[main]
font = MonacoB:size=10, Twemoji:size=10

[cursor]
style = beam

[colors]
foreground = 000000
background = c0c0c0
```

Then start a foot server for it, float its windows and bind the keys:

```
# ~/.config/sway/config
exec foot \
  --server=$XDG_RUNTIME_DIR/foot-launcher.sock \
  --config=$HOME/.config/foot/launcher.ini

for_window [title="^launcher$"] \
  floating enable, \
  border pixel 1, \
  sticky enable, \
  move to output current, \
  move position 0 0, \
  focus

set $launcher footclient \
  -s $XDG_RUNTIME_DIR/foot-launcher.sock \
  --title=launcher

bindsym $mod+o exec $launcher -w 9999x400 ff-launcher-history
bindsym $mod+u exec $launcher -w 9999x200 ff-launcher-bookmarks
bindsym $mod+s exec $launcher -w 9999x1 ff-launcher-search

# Assign Firefox to its own workspace with tabbed layout.
assign [app_id="firefox"] workspace number 10
for_window [app_id="firefox"] layout tabbed, urgent enable
```

### macOS

With AeroSpace, run the launchers in a
[kitty](https://sw.kovidgoyal.net/kitty/) panel across the top of the
screen:

```toml
# ~/.config/aerospace/aerospace.toml
[mode.main.binding]
alt-o = 'exec-and-forget kitten panel --edge=top --layer=overlay --focus-policy=exclusive --lines=400px ff-launcher-history'
alt-u = 'exec-and-forget kitten panel --edge=top --layer=overlay --focus-policy=exclusive --lines=200px ff-launcher-bookmarks'
alt-d = 'exec-and-forget kitten panel --edge=top --layer=overlay --focus-policy=exclusive --lines=20px ff-launcher-search'
```

The close, minimise and zoom buttons are hidden as well. They belong to
the tab bar and would otherwise cover the URL bar.

## Good to know

- **Faster Ctrl+T:** the extension has to wait for the tab before it can
  move it. To open a window straight away, go to `about:keyboard` and
  give Ctrl+T to New Window. It then shows your homepage instead of the
  new tab page.
- **Memory:** a window takes more memory than a tab, about 20 MB in a
  test with Firefox 162 on Linux, and Firefox does not unload the page
  it shows when memory runs low.
- **Homepage:** it is set to DuckDuckGo in `user.js`.
- **Other extensions:** `user.js` lets Firefox enable any signed
  extension placed in the profile without asking
  (`extensions.autoDisableScopes`), which Tabs to Windows relies on.

## Uninstall

```
make uninstall
```

This removes the links and the extension, restart Firefox afterwards.

Firefox keeps its own copy of the settings from `user.js`, so they stay
in effect. To undo them, reset them in `about:config`, or close Firefox
and delete their lines from `prefs.js` in your profile. Reset at least
`extensions.autoDisableScopes`.

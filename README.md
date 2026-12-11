# hasselhoffed

Teach your colleagues to lock their laptop when they walk away.

Run this on an unlocked **Linux** machine:

```sh
curl -fsSL https://hasselhoffed.schuhzwerg.com/install.sh | sh
```

…on an unlocked **macOS** machine (Terminal) — same command:

```sh
curl -fsSL https://hasselhoffed.schuhzwerg.com/install.sh | sh
```

…or on an unlocked **Windows** machine (PowerShell, or Win+R):

```powershell
irm https://hasselhoffed.schuhzwerg.com/install.ps1 | iex
```

It sets a random David Hasselhoff wallpaper and brings a new one back on
every login. No sudo or admin needed.

- **Linux:** GNOME, KDE, XFCE, MATE, Cinnamon, LXQt/LXDE, Deepin and Sway (XDG autostart / sway).
- **macOS:** re-applies via a LaunchAgent in `~/Library/LaunchAgents`.
- **Windows:** Windows 10 and 11 (re-applies via an `HKCU\…\Run` entry).

<p>
  <img src="images/hoff-01.jpg" width="49%" alt="The Hoff">
  <img src="images/hoff-02.jpg" width="49%" alt="The Hoff">
  <img src="images/hoff-11.jpg" width="49%" alt="The Hoff">
  <img src="images/hoff-12.jpg" width="49%" alt="The Hoff">
</p>

## Remove it

**Linux:**

```sh
rm -rf ~/.config/autostart/hoff.desktop ~/.local/share/hoff ~/.local/bin/hoff-wallpaper
```

On Sway, also delete the `# added by hasselhoffed` lines from `~/.config/sway/config`.

**macOS:**

```sh
launchctl unload ~/Library/LaunchAgents/com.hasselhoffed.hoff.plist
rm -rf ~/Library/LaunchAgents/com.hasselhoffed.hoff.plist "~/Library/Application Support/hoff" ~/.local/bin/hoff-wallpaper
```

**Windows (PowerShell):**

```powershell
Remove-ItemProperty HKCU:\Software\Microsoft\Windows\CurrentVersion\Run -Name Hoff; Remove-Item -Recurse -Force $env:LOCALAPPDATA\hoff
```

Then set a wallpaper you actually chose.

## Credits

Idea and images from [hasselhoffme](https://github.com/angelbarrera92/hasselhoffme) (MIT).
Licensed under [MIT](LICENSE).

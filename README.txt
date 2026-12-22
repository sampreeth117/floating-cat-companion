FLOATING CAT - PHASE 1
Windows 10 / 11

1. Extract the entire ZIP to a folder on your Windows PC.
2. Double-click Start-Cat.cmd. Its PowerShell console starts minimized; leave it running.
3. The turquoise cat appears near the lower-right corner of your active display.

CONTROLS
- Click the cat: it jumps, blushes, and displays a heart.
- Hold the left mouse button and drag to reposition.
- Right-click the cat: pet, summon, hide, or exit.
- Use the notification-area icon (possibly inside the ^ overflow) to show,
  hide, exit, or toggle follow-active-monitor behavior.
- Double-click the tray icon to summon it.

DESIGN
A clean, simplified vector character based on the supplied turquoise cat
pendant reference. Pointed ears, two large eyes, tiny legs and curled tail.
No necklace, photo background, or other personal imagery is included.
Character.svg is the standalone editable vector artwork.

TECHNICAL NOTES
Native PowerShell 5.1 + WPF. No server, API key, npm, Rust, internet or
external dependencies are required. The launcher uses execution policy
Bypass for its own PowerShell process only; it does not change policy
system-wide. The source is readable in a text editor.
This version is intended for ordinary Windows desktop applications, not
secure desktop/UAC screens, lock screens, or exclusive full-screen games.
Mixed-DPI and multi-monitor configurations should be tested on your PC.
No screen content is captured. The app reads the active window's monitor,
cursor coordinates and mouse button state to position the companion.
No files are uploaded by the app; nothing is installed, no autostart is
configured, and no network ports are opened.
Windows runtime testing has not yet been performed.

To uninstall: exit from the tray menu and delete the extracted folder.

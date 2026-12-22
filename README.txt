FLOATING CAT - PHASE 3
Windows 10/11 | Portable | Fully offline

START
1. Exit any earlier Floating Cat version using its notification-area icon.
2. Extract the entire ZIP into a new folder. Keep the Sounds folder and Phase3.ps1 beside CatCompanion.ps1.
3. Double-click Start-Cat.cmd. Its PowerShell console stays minimized.

INTERACTIONS
- LEFT CLICK: a happy smile, blush, hearts and meow. Repeated clicks add
  happiness and trigger purring. Repeated clicks sustain the purr without
  restarting it; it stops when the happy reaction ends.
- HOVER: no petting, happiness or audio.
- DRAG: she dangles with spring-joint ragdoll movement and a pickup sound;
  dropping her enables gravity, bounce, and a quiet startled meow on larger impacts.
- Shaking back and forth repeatedly may make her annoyed briefly, with
  frowning eyes, tail agitation and a grumbly sound. Click to cheer her up.
- 12 seconds of no interaction with her: stretch.
- 23 seconds: yawn.
- 45 seconds: sleep, with closed eyes and Zz animation. The supplied purr
  plays at sleep onset and repeats every 22 seconds until she wakes.
  Muting, hiding and fullscreen still silence her.
- Her moods are shown in the system tray menu: Calm, Happy, Playful,
  Startled, Annoyed, Sleepy, or Sleeping.

PLAY
- Right-click the cat or its tray icon, select Play: chase cursor. She runs
  toward the pointer horizontally for 10 seconds, leaving a safety gap.
  A playful chirp plays at the start. This is a deliberate game and does
  not count as a happy pet reaction.
- Wander while awake (tray option, OFF by default): occasional short walk
  on the current display while awake. It never delays the 45-second nap.
- She can land above the taskbar or on a foreground non-maximized window.
  Gravity, window-edge landing, and active-monitor following can be toggled.

PHASE 3: CONTEXT AWARENESS
- The cat can identify broad categories of the foreground Windows application:
  coding (VS Code, Antigravity, Cursor, etc.), browsers (including Brave),
  office, communication, media, terminal, creative, files, desktop and gaming.
  Context awareness only reads the foreground process name locally.
  She cannot identify a web page, Odoo screen, browser tab or meeting activity.
- A short, silent speech bubble and gentle head tilt react to category changes
  after about two seconds. Context messages are rate-limited to once per
  45 seconds and won't force happiness, wake her or reset the sleep timer.
  Unknown applications are labeled Other. Classification uses a fixed list.
- Tray > Context awareness shows the current category and lets you disable
  app reactions independently of power alerts.
- On battery-capable devices, she shows battery %, reacts to AC connection
  and disconnection, and reminds you to plug in at 20% or less. The initial
  low-battery alert repeats only after recovery or reconnection. Battery is
  sampled every 10 seconds; PCs without battery data show not available.

PHASE 3: REMINDERS
- Tray > Reminders > Set / replace one-time timer: enter a short message
  and a delay in minutes (1 to 1440). One active timer; setting a new one
  replaces it. Cancel it using the same submenu.
- Repeating break reminder: choose 25 or 50 minutes, 1 minute for testing,
  or Off (default). This is elapsed wall-clock time while the app runs,
  not measured work time. It is not a calendar alarm.
- A due timer or break stays pending if hidden, in fullscreen, dragging, or
  in Quiet / work mode. Once visible and allowed, it shows without sound.
  Due reminders take precedence over power/context messages; at most one
  message is displayed at a time, with no replay flood.
- The tray shows remaining minutes, pending status, and last displayed
  message (in-memory). Reminders and settings do not survive an app restart.
  A timer due when the PC sleeps can display after resume if the app survives.
- No notification-center pop-ups, network connections or calendar access.
  Mute sounds affects sound only, while Quiet / work mode suppresses
  automatic context messages, reminders and power messages as well.

FULLSCREEN PROTECTION (ALWAYS ON)
- When the foreground window covers its entire monitor, or Windows reports
  fullscreen Direct3D/presentation mode, she automatically hides, stops
  sound, clears any contextual/reminder bubble, and cancels chasing/wandering.
- Fullscreen video in browsers, media players, borderless games and
  presentations should be detected using window bounds, not video pixels.
- Exiting fullscreen restores her after a short debounce, unless you hid
  her yourself. It does not play a greeting when restoring.
- Normal maximized windows with a visible taskbar are not considered fullscreen.
- An ordinary captioned maximized window on an auto-hide taskbar is excluded.
  Unusual fullscreen apps that look identical to maximized windows may not
  be detected; fullscreen detection is a Windows geometry/state heuristic.
  Use Hide cat from the tray if needed.

SOUND AND QUIET CONTROLS
- Sound volume: 15%, 35% (default), 65%, 100%.
- Mute sounds: stop and disable sound only; animations keep running.
- Quiet / work mode: mute sound and disable chase and automatic wander,
  and context bubbles, while retaining ordinary click animations and physics.
- Show / summon, Hide cat, Exit are available in the tray.
  The icon may be in the Windows notification overflow (^).
- Options are session-only; restarting restores defaults.

SOUNDS
Only the six user-selected sounds from Sounds.zip are bundled:
- Soft meow: startup or summon.
- Happy meow: first click.
- Purring: repeated clicks while happy and periodically during sleep.
- Surprised meow: pickup and stronger landing.
- Annoyed: vigorous back-and-forth shaking.
- Playful chirp: start the intentional chase game.

Converted to PCM WAV for Windows playback, with no extra audio added.
Yawning, hover and passive wandering are silent.
Source filenames and licensing caveat are in Sounds/CREDITS.txt.
No audio is recorded by the companion.

LIMITATIONS AND PRIVACY
No API, server, network ports, camera, microphone, clipboard, screen capture
or key logging. Cursor coordinates, left mouse button state and foreground
window geometry are used for desktop positioning and physics. Foreground
process names are used only for local context classification. No window
titles, file contents, browser data, history or screenshots are collected.
Battery status and active reminder text remain local to the running app.
No installation or autostart. Phase 4 AI/voice is not included. Launcher uses execution policy Bypass only
within its own PowerShell process. Windows PowerShell 5.1 and WPF are built
into supported Windows versions; audio requires a functional Windows audio
output. Mixed-DPI displays, live audio playback and Windows desktop behavior
still need on-device testing, including fullscreen entry and exit. Ragdoll-style physics use 2D damped springs,
not a full rigid-body engine. Window ledges approximate the active window's
rectangle. No secure desktop/UAC, lock screen or exclusive fullscreen support.
Exit the tray application and delete the extracted folder to uninstall.

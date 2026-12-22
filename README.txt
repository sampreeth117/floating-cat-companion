FLOATING CAT - PHASE 2.1
Windows 10/11 | Portable | Fully offline

START
1. Exit any earlier Floating Cat version using its notification-area icon.
2. Extract the entire ZIP into a new folder. Do not move the Sounds folder.
3. Double-click Start-Cat.cmd. Its PowerShell console stays minimized.

INTERACTIONS
- LEFT CLICK: a happy smile, blush, hearts and meow. Repeated clicks add
  happiness and may trigger purring (audio is rate-limited).
- HOVER: no petting, happiness or audio.
- DRAG: she dangles with spring-joint ragdoll movement and a pickup sound;
  dropping her enables gravity, bounce, and a quiet startled meow on larger impacts.
- Shaking back and forth repeatedly may make her annoyed briefly, with
  frowning eyes, tail agitation and a grumbly sound. Click to cheer her up.
- 12 seconds of no interaction with her: stretch.
- 23 seconds: yawn.
- 45 seconds: sleep. A quiet snore plays when falling asleep and periodically
  afterward; mute sounds or use Quiet / work mode if preferred.
- Her moods are shown in the system tray menu: Calm, Happy, Playful,
  Startled, Annoyed, Sleepy, or Sleeping.

PLAY
- Right-click the cat or its tray icon, select Play: chase cursor. She runs
  toward the pointer horizontally for 10 seconds, leaving a safety gap.
  This is a deliberate game and does not count as a happy pet reaction.
- Wander while awake (tray option, OFF by default): occasional short walk
  on the current display while awake. It never delays the 45-second nap.
- She can land above the taskbar or on a foreground non-maximized window.
  Gravity, window-edge landing, and active-monitor following can be toggled.

FULLSCREEN PROTECTION (ALWAYS ON)
- When the foreground window covers its entire monitor, or Windows reports
  fullscreen Direct3D/presentation mode, she automatically hides, stops
  sound, and cancels chasing/wandering.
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
  while retaining ordinary click animations and physics.
- Show / summon, Hide cat, Exit are available in the tray.
  The icon may be in the Windows notification overflow (^).
- Options are session-only; restarting restores defaults.

SOUNDS
Real recordings of domestic cats: short meows, purring, growling, and
snoring. landing.wav is a quiet real meow rather than a synthetic thud.
All effects are bundled as mono PCM WAV files. Credits and licenses are
in Sounds/CREDITS.txt. No audio is recorded by the companion.

LIMITATIONS AND PRIVACY
No API, server, network ports, camera, microphone, clipboard, screen capture
or key logging. Cursor coordinates, left mouse button state and foreground
window geometry are used solely for desktop positioning and physics.
No installation or autostart. Launcher uses execution policy Bypass only
within its own PowerShell process. Windows PowerShell 5.1 and WPF are built
into supported Windows versions; audio requires a functional Windows audio
output. Mixed-DPI displays, live audio playback and Windows desktop behavior
still need on-device testing, including fullscreen entry and exit. Ragdoll-style physics use 2D damped springs,
not a full rigid-body engine. Window ledges approximate the active window's
rectangle. No secure desktop/UAC, lock screen or exclusive fullscreen support.
Exit the tray application and delete the extracted folder to uninstall.

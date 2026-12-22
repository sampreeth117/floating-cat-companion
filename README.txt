COMPLETE EDITION - QUICK START
- Extract the entire private package into a permanent folder.
- Close the previous cat first. Preserve CharacterProfiles.json and CompanionSettings*.json.
- Double-click Build-Exe.cmd once to compile and launch FloatingCat.exe using
  Windows' built-in .NET Framework compiler. This GUI executable hosts the existing
  PowerShell/WPF engine in-process, without a separate PowerShell console.
- Thereafter open FloatingCat.exe directly. Start-Cat.cmd remains a fallback.
- Enable Start with Windows again after moving folders or building the EXE.
- Source checkout on GitHub does not contain the downloaded recordings;
  the private ZIP contains the six original owner-provided WAV files.

NEW FEATURES (tray menu)
- Idle gaze follows the cursor, no happiness or sound from hover.
- Short taskbar walks, climb active window edge (non-maximized), edge peeking,
  grooming, sitting, curled lying and dream twitches. Ragdoll springs substep.
- Play: butterfly, bouncing ball, cursor-directed laser, toy mouse, or treat.
  These are small local animated props in her own overlay, not independent
  physical desktop windows. Automatic butterfly hunting is silent.
- Virtual treats increase persistent friendship. Clicks also earn points.
- Choose a sleeping basket or seasonal outfit. Character studio remains intact.
- Size slider: 40-150%; default 70%. Ctrl+Alt+H toggles primary cat visibility.
- Hide in selected applications: comma-separated process names, no .exe required;
  enter NONE to clear. Fullscreen/exclusions pause all activity and sound.
- Custom animation editor: enter numeric time and joint-angle keyframes, separated
  by semicolons; saved animation plays in the existing rig. No executable user code.
- Add another cat: up to three additional independent instances with separate
  profiles/settings; each can be closed from its own tray icon. Only primary
  cat registers hotkey and controls Windows startup.
- Settings save every 15 seconds and at normal exit. A smaller update rate during
  sleep and hiding reduces timer work. Settings stay in the extracted folder.
- Verify-Phase5.cmd validates PowerShell and actual WPF layout on Windows.
- No Windows execution test was available when this package was created:
  use TEST-CHECKLIST.txt before relying on fullscreen/game compatibility.

FLOATING CAT - DESKTOP PET COMPLETE EDITION (PHASE 6)
Windows 10/11 | Portable | Fully offline

START
1. Exit any earlier Floating Cat version using its notification-area icon.
2. Extract the entire ZIP into a new folder. Keep the Sounds folder and all bundled scripts beside CatCompanion.ps1.
3. Double-click Start-Cat.cmd. Its PowerShell console stays minimized.

START WITH WINDOWS (OPTIONAL)
- Extract the full ZIP to a permanent folder (not a temporary or ZIP viewer).
- In the cat's tray menu, click Start with Windows, or run Enable-Startup.cmd.
- A current-user Startup folder shortcut starts the companion automatically
  after Windows sign-in, with a hidden PowerShell console. No administrator
  access, registry change, service or scheduled task is required.
- The option is off initially; enabling it updates an earlier shortcut made
  by this companion. Keep this folder/path unchanged after enabling it.
  If you move or update the app into a different folder, enable startup again
  from that folder to update the shortcut.
- Disable with the same tray option or Disable-Startup.cmd. Exit stops the
  current session only; it does not disable startup for next sign-in.
- The OS may allow you to disable Startup apps separately; the shortcut's
  existence is what the app checks, not Windows policy or Task Manager state.

SIZE
- Default size is 70% of the original design; the tray size slider adjusts 40-150%.
  The logical rig, accessories and editor preview are unchanged; the actual
  window and physics footprint are smaller.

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
  plays once at sleep onset, only if at least 15 real-time minutes have
  elapsed since the last sleep purr. It never repeats within the same nap,
  even if she sleeps for hours. Petting purring is unchanged. Muting, hiding
  and fullscreen still silence her.
- Her moods are shown in the system tray menu: Calm, Happy, Playful,
  Startled, Annoyed, Sleepy, or Sleeping.

PLAY
- Right-click the cat or its tray icon, select Play: chase cursor. She runs
  toward the pointer horizontally for 10 seconds, leaving a safety gap.
  A playful chirp plays at the start. This is a deliberate game and does
  not count as a happy pet reaction.
- Wander while awake (tray option, ON by default): occasional short walk
  on the current display while awake. It never delays the 45-second nap.
- She can land above the taskbar or on a foreground non-maximized window.
  Gravity, window-edge landing, and active-monitor following can be toggled.

PHASE 3.1: VISUAL CONTEXT AWARENESS
- No text bubbles for app context. Coding tools (including Antigravity,
  VS Code, Cursor), ChatGPT/AI desktop apps, terminals and browsers trigger
  a little laptop with moving paws, blinking cursor and a downward gaze.
  Office and file apps trigger a reading/page-turn pose. Communication
  apps trigger an attentive head and eye movement. Media, desktop, creative
  and windowed gaming categories trigger a small paw-wave.
- Reactions occur on stable category changes (about two seconds) for five
  seconds. A seven-second spacing prevents overly frequent reactions.
  While already awake, an occasional repeat can occur after 25 seconds.
  A switch may briefly rouse a sleeping cat, then she returns to her nap
  if she has already been idle for 45 seconds. These reactions never reset
  the petting-idle timer, add happiness or play new audio.
- Tray > Context awareness > React to current app now previews the reaction.
  Context awareness only reads the foreground process name locally.
  Browser ChatGPT tabs get the browser/laptop pose; she cannot distinguish
  an Odoo screen, browser tab, actual code or chat content.
- The props move within the cat's own existing window; she never sends
  keystrokes, clicks, modifies code, reads screen content or takes focus.
  Disable reactions separately in the Context awareness menu.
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
  message (in-memory). Reminders do not survive an app restart; behavior settings do.
  A timer due when the PC sleeps can display after resume if the app survives.
- No notification-center pop-ups, network connections or calendar access.
  Mute sounds affects sound only, while Quiet / work mode suppresses
  automatic context messages, reminders and power messages as well.

PHASE 5: CHARACTER STUDIO
- Right-click the cat or tray icon > Customize character...
- Live preview uses the actual animated cat, not a separate generic drawing.
- Six presets: Original turquoise, Peach blossom, Lavender moon, Honey cream,
  Mint garden, Midnight blue.
- Click the fur, eyes, outline or accessory color swatches to open the
  Windows color picker. Fur changes preserve shading; original preset
  retains the original reference design.
- Headwear: None, Bow, Flower, Cap. Neckwear: None, Collar, Scarf, Bow tie.
  Glasses can be worn with either. Head accessories rotate with her head,
  neckwear rotates with her torso; props and clothing do not change physics.
- Select a saved character to preview it, or enter a new name to create a
  new profile. Save & use saves/updates that name and activates it. The
  profiles and active choice persist in CharacterProfiles.json in this
  extracted folder (up to 30 profiles). Preserve this file when upgrading.
- Cancel restores the appearance that was active before opening the editor.
  Restore original previews the default color and no accessories; Save & use
  applies it permanently. Original remains available as a preset.
- If fullscreen is detected, editor closes and unsaved preview is reverted.
  No extra overlay remains over games or video. Editor requires user input
  to open and is not always on top.
- This editor modifies the existing cat rig: it is not an arbitrary sprite
  importer, drawing program, or new character skeleton editor. The original
  pendant-derived silhouette, animation and sound behavior are unchanged.
- Phase 4 AI/chat, voice recognition and speech synthesis are intentionally
  removed in this build. The existing local reminders are in the tray.

FULLSCREEN PROTECTION (ALWAYS ON)
- When the foreground window covers its entire monitor, or Windows reports
  fullscreen Direct3D/presentation mode, she automatically hides, stops
  sound, clears reaction visuals/reminder bubbles, and cancels active
  drag/chase/wander safely. Her behavioral clock freezes, so sleep, mood
  progression, physics, animation, and app/power reactions are paused.
  Only a lightweight fullscreen detection timer remains running.
  User reminder deadlines remain wall-clock times and due reminders wait
  until she is visible again.
- Fullscreen video in browsers, media players, borderless games and
  presentations should be detected using full monitor bounds, not video pixels.
  Borderless games are detected even if Windows reports a maximized style.
  A previously detected fullscreen window on a different monitor keeps
  her paused when focus moves to another monitor.
- Exiting fullscreen restores her after a short debounce, unless you hid
  her yourself. It does not play a greeting when restoring.
- Normal maximized windows with a visible taskbar are not considered fullscreen.
- A full-monitor maximized window with an auto-hidden taskbar may also
  conservatively hide her to avoid overlapping a borderless game.
  Fullscreen detection remains a Windows geometry/state heuristic; unusual
  games, multiple simultaneous fullscreen apps or nonstandard overlays
  require on-device testing. Use Hide cat from the tray if needed.

SOUND AND QUIET CONTROLS
- Sound volume: 15%, 35% (default), 65%, 100%.
- Mute sounds: stop and disable sound only; animations keep running.
- Quiet / work mode: mute sound and disable chase and automatic wander,
  and contextual animations, while retaining ordinary click animations and physics.
- Show / summon, Hide cat, Exit are available in the tray.
  The icon may be in the Windows notification overflow (^).
- Appearance, position, sound, size, friendship, basket and behavior toggles persist locally; reminders remain session-only.

SOUNDS
Only the six user-selected sounds from Sounds.zip are bundled:
- Soft meow: startup or summon.
- Happy meow: first click.
- Purring: repeated clicks while happy and once at sleep onset subject to the 15-minute cooldown.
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
No installer; optional user sign-in startup shortcut. Launcher uses execution policy Bypass only
within its own PowerShell process. Windows PowerShell 5.1 and WPF are built
into supported Windows versions; audio requires a functional Windows audio
output. Mixed-DPI displays, live audio playback and Windows desktop behavior
still need on-device testing, including fullscreen entry and exit. Ragdoll-style physics use 2D damped springs,
not a full rigid-body engine. Window ledges approximate the active window's
rectangle. No secure desktop/UAC, lock screen or exclusive fullscreen support.
Disable Startup first, exit the tray application, then delete its folder to uninstall.

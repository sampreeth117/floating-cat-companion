FLOATING CAT - PHASE 4
Windows 10/11 | Portable | Local commands offline; optional local AI

START
1. Exit any earlier Floating Cat version using its notification-area icon.
2. Extract the entire ZIP into a new folder. Keep the Sounds folder, Phase3.ps1 and Phase4.ps1 beside CatCompanion.ps1.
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
- Wander while awake (tray option, OFF by default): occasional short walk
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
  message (in-memory). Reminders and settings do not survive an app restart.
  A timer due when the PC sleeps can display after resume if the app survives.
- No notification-center pop-ups, network connections or calendar access.
  Mute sounds affects sound only, while Quiet / work mode suppresses
  automatic context messages, reminders and power messages as well.

PHASE 4: TALK TO CAT
- Right-click her or the tray icon and choose Talk to cat... to open the
  separate chat window. It is deliberately opened by you, not automatically.
- Local commands work with no model, server, account or internet:
  "help", "time", "battery", "mood", "remind me in 5 minutes to stretch",
  "timer 10 Drink water", "cancel timer", "break 25", "break off",
  "quiet on", "quiet off", "mute on", "mute off".
  A new one-time reminder replaces the existing one. Break choices: 1, 25,
  50 minutes or off. Only these recognized user commands can change settings.
- General conversation is optional. Install and run Ollama separately, and
  have a compatible local model already installed. Use "ollama list" in a
  terminal to see the exact local model name. In the chat, enable local AI
  and enter that name. The app sends typed chat and up to six previous AI
  exchanges to http://127.0.0.1:11434/v1/chat/completions only when enabled.
  Use a locally hosted model, not a remote/cloud model. No API key, ChatGPT
  account or subscription integration; app does not install/download models.
  If the model is missing, the connection fails or times out, commands still
  work and the user gets an error in chat. General chat without a model is
  not an AI conversation. Model output is text only, never executed.
- Speak is push-to-talk, using Windows System.Speech local recognition.
  It listens for one utterance (not always-on); review the recognized
  input and click Send. This needs a microphone, Windows permission and
  an installed compatible offline dictation recognizer. If unavailable,
  typing remains functional. Accuracy/language support depends on Windows.
- Speak replies is optional and off by default: uses installed Windows
  text-to-speech voice, not any new cat recordings. Mute/quiet/fullscreen
  silence speech. Stop cancels speech, listening and any active AI request.
- Chat logs and commands are in memory only, reset on app exit; Clear chat
  removes both chat history and general AI context. Local reminder text
  and messages are not automatically provided to the AI unless typed by you.
  Closing the chat hides it. Fullscreen or manual Hide cancels ongoing speech,
  listening and client-side AI request and hides the chat without reopening
  it on return; a local server may take time to stop processing a cancelled
  request. No cat bubble, voice or chat appears over detected fullscreen.
  You may reopen chat manually once visible again.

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
No companion-hosted API/server or ports, camera, clipboard, screen capture
or key logging. Optional chat only connects to the local Ollama port when
explicitly enabled; microphone access occurs only after Speak is clicked.
Cursor coordinates, left mouse button state and foreground
window geometry are used for desktop positioning and physics. Foreground
process names are used only for local context classification. No window
titles, file contents, browser data, history or screenshots are collected.
Battery status and active reminder text remain local to the running app.
No companion installation or autostart. Optional general AI requires an
existing local Ollama model, and voice needs installed Windows speech support.
Launcher uses execution policy Bypass only
within its own PowerShell process. Windows PowerShell 5.1 and WPF are built
into supported Windows versions; audio requires a functional Windows audio
output. Mixed-DPI displays, live audio playback and Windows desktop behavior
still need on-device testing, including fullscreen entry and exit. Ragdoll-style physics use 2D damped springs,
not a full rigid-body engine. Window ledges approximate the active window's
rectangle. No secure desktop/UAC, lock screen or exclusive fullscreen support.
Exit the tray application and delete the extracted folder to uninstall.

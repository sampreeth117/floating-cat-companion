FLOATING CAT - PHASE 1.1.1
Windows 10 / 11 | Offline | No installation

GET STARTED
1. Exit Phase 1 using its system tray menu (both versions share the
   same single-instance lock).
2. Extract this ZIP into a NEW folder, keeping the previous version
   if you want to roll back.
3. Double-click Start-Cat.cmd. The PowerShell window starts minimized.

PLAY
- Click: happy closed eyes, a broad smiling mouth, blush, bobbing and hearts.
- Only a completed left click makes her happy. Repeated clicks build up
  happiness. Hovering or moving the cursor over her has no effect.
  Dragging and releasing do not count as petting.
- Hold the left button and drag. The head, body, legs and tail flex on
  separate spring-damped joints; release to drop or toss it.
- It falls under gravity, bounces, settles and squishes on impact.
- The working-area bottom is the floor (typically above the taskbar).
  It can also land on the top edge of the active non-maximized window.
- Without interaction with the cat: stretch after 12 seconds, yawn after
  23 seconds, sleep after 45 seconds. Click to wake.
- Blink, ear twitches, gentle breathing and tail motion run during idle.

CONTROLS
Use the tray icon (possibly behind the Windows notification overflow arrow):
  Show / summon, Hide, Follow active monitor,
  Gravity and ragdoll physics, Land on active window, Exit.
  Disable gravity to leave the cat floating exactly where released.
  Disable landing on active window to use the working-area floor only.
Right-click the cat for quick actions.

IMPLEMENTATION AND LIMITS
This is 2D spring-joint ragdoll-style animation, not a full rigid-body
physics engine. Landing surfaces approximate the foreground window rectangle
and monitor working area; it does not detect all window edges or furniture.
The app does not capture screen content, monitor typing, open network ports,
use an API, play sounds or set itself to start automatically. Sound is planned
for Phase 2. Sleep is based on interaction with the cat, not PC-wide inactivity.
Windows native PowerShell 5.1 and WPF; the launcher bypasses execution policy
only for its own PowerShell process. No system-wide policy change is made.
The source and artwork are included. Windows runtime and mixed-DPI behavior
still require verification on a Windows PC. Secure UAC desktop, lock screen
and exclusive fullscreen games are not supported.
To uninstall, exit from the tray menu and delete the extracted folder.

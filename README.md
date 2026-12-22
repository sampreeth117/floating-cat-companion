# Floating Cat Companion

An original turquoise desktop companion for Windows 10/11. Offline, transparent WPF overlay, no AI, server, or microphone.

## Download

[**Latest portable Windows release**](https://github.com/sampreeth117/floating-cat-companion/releases/latest)

Download the Windows ZIP, extract the complete folder, and double-click `FloatingCat.exe`. The public release is silent because the original recordings' redistribution rights are unconfirmed. The executable and scripts remain portable together.

Release builds are automated from [VERSION](VERSION). To publish a new stable version, update VERSION and [RELEASE-NOTES.md](RELEASE-NOTES.md), then push to main. Published versions are not overwritten.

## Demo

[![Floating Cat action preview — animated illustration](docs/floating-cat-preview.gif)](https://github.com/sampreeth117/floating-cat-companion/raw/refs/heads/main/docs/floating-cat-demo.mp4)

[Watch or download the complete demo (MP4)](https://github.com/sampreeth117/floating-cat-companion/raw/refs/heads/main/docs/floating-cat-demo.mp4)

The full feature showcase is an animated illustration made from the app's WPF character rig, not a recording of a live Windows session. The timings are compressed, and the video is silent because public redistribution rights for the original audio are unconfirmed.

- **00:00–00:28** — introduction, petting, drag physics, walking, climbing, resting and dreaming.
- **00:28–00:42** — cursor chase, butterfly hunt, toys, treats and friendship.
- **00:42–00:51** — app-context reactions, media, reminders and battery alerts.
- **00:51–01:08** — customization, size, baskets, keyframe animations and multiple cats.
- **01:08–01:22** — fullscreen hiding, settings, startup and portable executable.


- Read [README.txt](README.txt) for controls and installation.
- Build and launch the console-free GUI host: double-click **Build-Exe.cmd** on Windows. The host runs the existing PowerShell/WPF engine in-process. Keep the scripts alongside the executable.
- Run **Verify-Phase5.cmd** using the private package; for source without audio use `powershell -STA -File Verify-Phase5.ps1 -PublicSource`.
- See [TEST-CHECKLIST.txt](TEST-CHECKLIST.txt) for interactive verification.
- Audio is not included in this public repository; see [AUDIO-NOTICE.md](AUDIO-NOTICE.md).

# Floating Cat Companion

An original turquoise desktop companion for Windows 10/11. Offline, transparent WPF overlay, no AI, server, or microphone.

- Read [README.txt](README.txt) for controls and installation.
- Build and launch the console-free GUI host: double-click **Build-Exe.cmd** on Windows. The host runs the existing PowerShell/WPF engine in-process. Keep the scripts alongside the executable.
- Run **Verify-Phase5.cmd** using the private package; for source without audio use `powershell -STA -File Verify-Phase5.ps1 -PublicSource`.
- See [TEST-CHECKLIST.txt](TEST-CHECKLIST.txt) for interactive verification.
- Audio is not included in this public repository; see [AUDIO-NOTICE.md](AUDIO-NOTICE.md).

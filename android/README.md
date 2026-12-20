# NALA Android voice prototype

Target: Samsung Galaxy S24 Ultra, Android. Native Kotlin client. First milestone: user starts a microphone foreground service from a visible activity; persistent notification with stop control; local wake-word detector for 'Ehi Nala'; only after detection open an authenticated voice session to the cloud core. Use short-lived session credentials issued by backend, never embed provider secrets. Stop capture on request, provide visible microphone status, and do not bypass lock screen. Android background microphone and battery restrictions require real-device testing. Reboot and force-stop recovery are not guaranteed. Alternative: user selects Nala as default assistant if supported.

Acceptance: screen-on and screen-off wake-word tests, Italian conversation, interruption, network loss, microphone revocation, battery usage, and no pre-wake audio transmission. No claim of working APK until compiled and tested.

Status: implementation contract only; Android SDK build, wake-word model, backend and device tests pending.

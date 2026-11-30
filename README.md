# ZoneShift - Per-App Timezone Spoofer for Wallpaper Engine

[![Windhawk Marketplace](https://img.shields.io/badge/Windhawk%20Marketplace-PR%20%238144-7952b3?style=flat-square&logo=windows&logoColor=white)](https://github.com/ramensoftware/windhawk-mods/pull/8144)
[![Windhawk Mod](https://img.shields.io/badge/Windhawk-Mod-0078D7?style=flat-square&logo=windows&logoColor=white)](https://windhawk.net/mods/zoneshift)
[![Language](https://img.shields.io/badge/Language-C%2B%2B20-blue.svg?style=flat-square)](https://en.wikipedia.org/wiki/C%2B%2B20)
[![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%7C%2011%20(x86%20%2F%20x64)-brightgreen.svg?style=flat-square)]()
[![License](https://img.shields.io/badge/License-MIT-green.svg?style=flat-square)](LICENSE)

> **Spoof the timezone and local clock for Wallpaper Engine without changing your Windows PC clock or affecting any other running program.**

---

## Why ZoneShift for Wallpaper Engine?

Wallpaper Engine wallpapers frequently feature live clocks, world time dashboards, and dynamic day/night cycles:

- **Live Web Wallpapers (Chromium / CEF)**:
  - Web-based clock wallpapers display the local time of Tokyo, London, New York, or any chosen global city.
  - Your Windows taskbar clock stays on your real local time while your desktop wallpaper displays your favorite aesthetic timezone.
- **Scene Wallpapers (DirectX 2D / 3D)**:
  - Scene wallpapers with dynamic solar cycles, sun/moon trajectories, and morning/evening lighting adjust to the spoofed timezone in real time.
- **Edge WebView Wallpapers**:
  - Seamlessly hooks modern Edge WebView2 wallpaper hosts (`edgewallpaper32.exe` / `edgewallpaper64.exe`).
- **Complete Application Isolation**:
  - Out of the box, ZoneShift injects exclusively into Wallpaper Engine processes. Your daily browsers, communication tools, and system applications remain 100% untouched.

---

## Technical Architecture

Windows applications query time across multiple OS layers. Simple environment variables (`TZ`) are ignored by Win32, WinRT, and Chromium. **ZoneShift** operates at the kernel, Win32, and ICU boundaries within target processes:

```
+-------------------------------------------------------------+
|    Target Application (Wallpaper Engine Processes)          |
+---------------------+---------------------+-----------------+
                      |                     |
                      v                     v
                 Win32 Clock           Chromium / ICU
             +-----------------+   +--------------------+
             |  GetLocalTime   |   | GetDynamicTime-    |
             | FileTimeToLocal |   | ZoneInformation    |
             +--------+--------+   +---------+----------+
                      |                      |
                      +----------+-----------+
                                 |
                                 v
                 [ ZoneShift Injected Mod Engine ]
                    (SRWLock-Protected State)
                                 |
            +--------------------+--------------------+
            |                                         |
            v                                         v
   Windows ICU (icu.dll)                    Direct Enum Registry
(Maps all IANA identifiers)             (Exact Windows Key Lookup)
```

### Core APIs Intercepted

1. **`GetDynamicTimeZoneInformation` & `GetTimeZoneInformation`**:
   - Primary modern APIs used by Chromium, Electron, CEF, Node.js, and Windows applications. Returns the spoofed timezone key, bias, and dynamic daylight status.
2. **`GetLocalTime`**:
   - Intercepts Win32 local clock requests. Converts true UTC system time to the target timezone (with DST precision) before returning it to DirectX scene wallpapers, game engines, and native UI widgets.
3. **`SystemTimeToTzSpecificLocalTime[Ex]` & `TzSpecificLocalTimeToSystemTime[Ex]`**:
   - Overrides default system conversions when applications pass `NULL` timezone structures.
4. **`FileTimeToLocalFileTime` & `LocalFileTimeToFileTime`**:
   - Converts 64-bit UTC file times into local time according to the spoofed timezone bias.
5. **`NtQuerySystemInformation` (`SystemTimeOfDayInformation`)**:
   - Replaces low-level NT kernel `TimeZoneBias` and `TimeZoneId`.
6. **Registry Spoofing (`RegQueryValueExW`)**:
   - Intercepts queries targeting `TimeZoneKeyName` and `ActiveTimeBias`.
7. **Windows ICU Dynamic Translation**:
   - Loads `ucal_getWindowsTimeZoneID` from `icu.dll` (Windows 10 1903+) to automatically map any standard IANA timezone identifier (e.g., `Europe/Warsaw`, `America/Mexico_City`, `Asia/Tokyo`) to its Windows standard equivalent.
8. **Thread-Safe State Synchronization**:
   - Mod state is protected by an `SRWLOCK` in shared/exclusive mode, eliminating race conditions during live settings updates.
9. **`WM_TIMECHANGE` Propagation**:
   - When settings are altered in Windhawk, ZoneShift posts `WM_TIMECHANGE` to the application's top-level windows so Chromium/CEF time monitors update immediately.

---

## Important Safety & Compatibility Notes

- **Default Inclusions**:
  By default, ZoneShift only targets Wallpaper Engine processes (`wallpaper32.exe`, `wallpaper64.exe`, `webwallpaper32.exe`, `webwallpaper64.exe`, `edgewallpaper32.exe`, `edgewallpaper64.exe`, `ui32.exe`, `wallpaperui.exe`) so that other applications on your system remain unaffected out of the box.
- **Web Wallpapers and Time Shifting**:
  Chromium/CEF web wallpapers evaluate local time via ICU using the spoofed `TimeZoneKeyName` and UTC time. To apply an artificial minute offset in web wallpapers, enable `Shift UTC Time`.
- **Shifting UTC Time in Browsers**:
  If you manually add web browsers to the inclusion list and enable `Shift UTC Time` (`spoofUtcTime`), `GetSystemTime` will be altered. Shifting UTC time in browsers by more than a few minutes may cause HTTPS security certificate validation failures (certificates will appear not yet valid or expired), invalid TOTP two-factor authentication codes, and cookie expiration errors. Keep this option turned off unless specifically required for web wallpapers.

---

## Targeting Specific Custom Applications (Optional)

ZoneShift is optimized for Wallpaper Engine, but you can opt-in any specific application:
1. Open the **Windhawk UI** -> Click on **ZoneShift**.
2. Navigate to the **Details** tab -> **Advanced**.
3. Under **Process inclusion list**, add your specific executable name (e.g. `yourapp.exe`).
4. Click **Save**.

---

## Mod Settings

| Setting | Type | Description | Default |
| :--- | :--- | :--- | :--- |
| **Target Time Zone** | Dropdown | Choose from popular global presets or select `Custom`. | `Tokyo Standard Time` |
| **Custom Time Zone Key** | Text | If Custom is selected, enter any Windows Time Zone Key Name or standard IANA identifier (e.g. `Asia/Tokyo`, `Europe/Warsaw`). | `""` |
| **Custom Time Shift (Minutes)** | Number | Positive or negative minute offset added to local time (e.g. `120` adds 2 hours). Set to `0` for normal time. | `0` |
| **Shift UTC Time** | Toggle | Applies the time shift to `GetSystemTime`. Keep OFF for standard timezone spoofing. | `false` |

---

## License

MIT License. Developed by [Dev-StudioCode](https://github.com/Dev-StudioCode).

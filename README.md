# Baton

A small macOS app that lists the Zwift rides saved in `~/Documents/Zwift/Activities` over the last 14 days and uploads the ones you pick to intervals.icu. The upload is Zwift's original FIT file, so intervals.icu merges it with the Strava copy and the companion app can show it.

## Build

```
scripts/build-app.sh
open build/Baton.app
```

Copy `build/Baton.app` to `/Applications` to keep it. The first launch asks for access to the Documents folder.

## Set up

Open Settings (⌘,) and paste your intervals.icu API key, found on intervals.icu under Settings, Developer settings. It is stored in the Keychain.

Uploads are recorded in `~/Library/Application Support/Baton/uploads.json`.

## Test

```
swift test
```

## Icon

`Resources/Baton.icns` is generated from `Resources/baton.svg`:

```
swift scripts/make-icon.swift Resources/baton.svg /tmp/Baton.iconset
iconutil -c icns /tmp/Baton.iconset -o Resources/Baton.icns
```

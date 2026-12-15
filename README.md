<p align="center">
  <img src="docs/icon.png" width="128" alt="Baton icon: a running track bend with staggered green start lines">
</p>

<h1 align="center">Baton</h1>

<p align="center">
  Hand your Zwift rides to intervals.icu, one click each.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-15%2B-black" alt="macOS 15 or later">
  <img src="https://img.shields.io/badge/Swift-6-black" alt="Swift 6">
  <img src="https://img.shields.io/badge/license-MIT-black" alt="MIT license">
</p>

<p align="center">
  <img src="docs/screenshot.png" width="560" alt="Baton listing Zwift rides, with Upload buttons for rides intervals.icu doesn't have yet">
</p>

## Why

intervals.icu can't pass on activities it receives from Strava, so the intervals.icu companion app and other connected apps never see them. A copy uploaded from anywhere else is fine. Zwift can sync to intervals.icu directly, but rides don't always arrive.

Baton finds the Zwift rides intervals.icu is missing and uploads Zwift's own FIT file for each one.

## What it does

- Lists the Zwift rides saved on your Mac over the last 14 days, with duration, distance, average power, heart rate and climbing.
- Checks which rides intervals.icu already has, whether they came from Zwift, Garmin, another app or Baton.
- Uploads the rest with one click, then links to the activity on intervals.icu.
- Shows the real error when an upload fails, with a Retry button.

## Install

You need macOS 15 or later. Download the zip from the latest [release](../../releases/latest), unzip it and move `Baton.app` to `/Applications`.

The app isn't notarized, so macOS blocks it the first time. Either allow it in System Settings › Privacy & Security › "Open Anyway", or run:

```sh
xattr -dr com.apple.quarantine /Applications/Baton.app
```

On first launch, macOS asks whether Baton can read your Documents folder, which is where Zwift saves rides.

### Build from source

You need Xcode 16 or later.

```sh
git clone https://github.com/helderasmoreira/baton.git
cd baton
scripts/build-app.sh --install
```

This builds the app, copies it to `/Applications` and opens it. Run the same command after pulling changes to update.

## Set up

1. On intervals.icu, open Settings, Developer settings, and copy your API key.
2. In Baton, open Settings (⌘,) and paste the key. Baton keeps it in your Keychain.

## How it works

- Baton reads the FIT files in `~/Documents/Zwift/Activities` and skips the one Zwift writes during a ride.
- Each time the list loads, Baton fetches your intervals.icu activities for the same 14 days. A ride counts as already there when an activity starts within a minute of it. Activities that came from Strava don't count, because intervals.icu doesn't share them.
- Upload sends the original FIT file, so intervals.icu sees a virtual ride with power, heart rate, cadence and the Zwift route.
- intervals.icu ignores a file it already has, so uploading the same ride twice is harmless. When the ride is also on Strava, intervals.icu matches the two by start time and keeps the uploaded copy.

## Privacy

Baton talks to intervals.icu and nothing else. Your API key stays in the Keychain, and the upload history stays on your Mac in `~/Library/Application Support/Baton/uploads.json`.

## Development

```sh
swift test
```

The app icon is generated from `Resources/baton.svg`:

```sh
swift scripts/make-icon.swift Resources/baton.svg /tmp/Baton.iconset
iconutil -c icns /tmp/Baton.iconset -o Resources/Baton.icns
```

## License

MIT. Baton isn't affiliated with Zwift, Strava or intervals.icu.

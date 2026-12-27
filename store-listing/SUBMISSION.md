# App Store submission checklist

What is ready in this folder, and what only the owner can do.

## Ready

| Item | File |
|---|---|
| Screenshots, 6.9" iPhone (1320×2868), 5 slides in the To-Do style | `screenshots/iphone-6.9/en/`; App Store Connect takes the 6.3" copies (1206×2622) in `screenshots/iphone-6.3/en/` (made by `scripts/store-assets.mjs`) |
| App Preview video, 6.9" iPhone (886×1920, 30 fps, 16.5 s, silent AAC) | `app-preview/iphone-6.9-en.mp4` |
| Subtitle (29/30), promotional text (133/170), keywords (98/100), description | `subtitle.txt`, `promotional_text.txt`, `keywords.txt`, `description.txt` |
| Notes for App Review | `review-notes.txt` |
| "What's New" text for version 0.2 | `whats-new.txt` |
| Privacy policy (draft) | `privacy-policy.md` |
| Privacy manifests (app: anonymous usage count, not linked, no tracking, UserDefaults CA92.1; widget: no data) | `Launcher/PrivacyInfo.xcprivacy`, `LauncherWidget/PrivacyInfo.xcprivacy` |
| No export-compliance question on upload | `ITSAppUsesNonExemptEncryption: false` in `project.yml` |
| Category: Productivity | `LSApplicationCategoryType` in `project.yml` |

A Release build for devices compiles without errors (`-configuration Release -sdk iphoneos`, unsigned).

## Decided and done

- Name on the App Store: **Digital Habits: Launcher** (like the other Digital Habits apps). Name on the home screen (under the icon): **DH Launcher** (`APP_DISPLAY_NAME`), since iOS cuts longer names off.
- Bundle ID `org.digitalhabits.launcher`, widget `.widget`, App Group `group.org.digitalhabits.launcher`, team Centre for Digital Habits CIC (`JD647S9RT6`). App Apple ID 6837922861.
- iPhone and iPad. 13" iPad screenshots: `screenshots/ipad-13/en/` (`DEVICE=ipad node scripts/store-assets.mjs`).
- Version 0.1 (build 4) went live on 23 November 2026, released automatically after review. Not in China mainland (it would need a security assessment and an AI-content declaration); not offered on Mac or Vision Pro.
- App Review contact: team@digitalhabits.org. Privacy: "Data Not Collected" up to 0.1.1; from the version with the usage count, "Usage Data > Product Interaction", not linked to the user, not used for tracking, purpose Analytics. Support URL digitalhabits.org, privacy policy digitalhabits.org/privacy-policy.

## Releasing an update

1. Raise `MARKETING_VERSION` in `project.yml`, then `BUILD=1 scripts/upload-app-store.sh` (raise `BUILD` for each re-upload of the same version).
2. In App Store Connect, add the new version (iOS App > +), fill in "What's New", attach the build, Add for Review, Submit.
3. The app's name can only be changed while a version is being prepared (App Information > Name).
4. From April 2027 uploads must be built with Xcode 27 (iOS 27 SDK) or later.

## Remake the pictures

```bash
node scripts/store-assets.mjs
```

The app pictures are in `source-pictures/` (iPhone 17 Pro simulator, black wallpaper, only DH Launcher in the dock). Take them again when the app looks different.

The video was recorded with `xcrun simctl io booted recordVideo`, then made constant 30 fps, cut and encoded with ffmpeg:

```bash
ffmpeg -i raw.mov -vf "fps=30,scale=-2:1920,pad=886:1920:(ow-iw)/2:0:black,format=yuv420p" -an cfr.mp4
ffmpeg -i cfr.mp4 -f lavfi -i anullsrc=channel_layout=stereo:sample_rate=44100 -filter_complex "[0:v]trim=start=2.0:end=18.5,setpts=PTS-STARTPTS[v]" -map "[v]" -map 1:a -c:v libx264 -profile:v high -r 30 -pix_fmt yuv420p -c:a aac -shortest app-preview/iphone-6.9-en.mp4
```

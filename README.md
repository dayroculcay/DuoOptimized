# DuoOptimized: foldable-aware Video, Music and Photos

A private presentation demo. One SwiftUI app with three tabs modeled on a video app, a music app and a photo feed. Each tab has a layout for the iPhone Duo's three postures:

| Tab | Closed (outer screen) | Open (inner screen) | Tabletop (half-open) |
|---|---|---|---|
| Video | 1-column feed → push to watch page | 2-column grid; watching = player \| up next | Player on top, info + up next on bottom |
| Music | Library + mini player → full-screen sheet | Library \| Now Playing (always visible) | Artwork on top, controls + queue on bottom |
| Photos | 1-column feed; comments as a sheet | Feed \| Explore grid or comments | Swipe photos on top, comments on bottom |

## 1. Set up the project (about 5 minutes)

1. Open **Xcode 27.1** → File → New → Project → iOS **App**.
   Name it `DuoOptimized`, Interface **SwiftUI**, Language **Swift**.
2. Delete the generated `ContentView.swift` and `DuoOptimizedApp.swift`.
3. Drag every `.swift` file from the `DuoOptimized/` folder into the project navigator
   (tick "Copy items if needed" and your app target).
4. Pick the **iPhone Duo** simulator and press ⌘R.

The app runs right away with colored placeholders where the images will go.

## 2. Add your screenshots

Crop **individual pieces** out of your screenshots, not whole screens. A full screenshot is one flat picture and can't reflow, which is exactly the problem the talk is about. Crops become *data* the layouts can rearrange.

Drag the crops into `Assets.xcassets` with these exact names:

| Name | What to crop | Count |
|---|---|---|
| `video1` … `video8` | video thumbnails | 8 |
| `channel1` … `channel8` | channel profile pictures | 8 |
| `album1` … `album6` | album / playlist covers | 6 |
| `post1` … `post6` | feed photos | 6 |
| `avatar1` … `avatar6` | poster profile pictures | 6 |

Then edit the titles, channel names, captions and usernames in `Content.swift` to match.
Any image you skip keeps its placeholder, so you can add them gradually.

**Real video playback (optional):** drag a short clip named `video1.mp4` (and so on) into the project with the app target ticked. Tapping that video then plays it. Without a clip, the watch page shows the thumbnail.

## 3. Live-demo script (about 2 minutes)

1. **Closed.** Scroll the Video feed and tap a video. *"Normal phone app."*
2. **Unfold** (simulator pose control) while it's playing. Playback continues, and the layout becomes player | up next.
   *"The layout changed, the state didn't."*
3. Tap the **posture badge** (top-right) → **Closed** while still unfolded.
   *"This is what an unoptimized app looks like on this screen: a stretched phone."* → back to **Automatic**.
4. **Photos.** Open comments on the folded phone (sheet), then unfold. The sheet becomes the right pane.
5. **Music.** Badge → **Tabletop**. Art on top, controls on the bottom. *"Watch on the top half, touch on the bottom half."*

## 4. Code to show on slides

| Concept | Where |
|---|---|
| Posture is decided once, at the top, from available space + hinge | `Layout.swift` → `PostureSettings.resolve`, `PostureReader` |
| Screens read `@Environment(\.posture)`, never "which device am I?" | top of each `*Tab.swift` |
| Never put content across the crease | `SplitAtHinge`, `StackAtHinge` in `Layout.swift` |
| State lives above layout, so a fold doesn't reset anything | `VideoPlayback`, `MusicPlayer`, `selected` |
| Same component reused in every posture | `NowPlayingControls`, `CommentsPanel`, `PlayerSurface` |
| Hooking up the real hinge sensor | `HingeBridge.swift` |

## Notes

- **Open vs closed** is detected from the window's short side (≥ 500 pt = open). The badge shows the live size, so check it on the simulator and adjust `PostureSettings.openThreshold` if needed.
- **Tabletop** is driven by the badge until `HingeBridge.swift` is connected to the iOS 27.1 hinge API.
- Before presenting, set `showHUD = false` in `Layout.swift` to hide the badge. Keeping it is useful for step 3, though.
- The tabs are named Video / Music / Photos and use SF Symbols, not the real apps' logos. Say which app each one represents when you present.

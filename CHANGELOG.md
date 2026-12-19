# Changelog

Versions follow the `VERSION` file; a release is a `vX.Y.Z` tag. Frame numbers here count from 0, like the project settings (the TVPaint timeline shows +1).

## 0.8.0 — 2026-12-19

### Added
- Every blending mode of TVPaint 11 is rendered (render and player): Light, Colorize, Hue, Saturation, Value, Sub, Sub2, Divide, Light2, Shade2, HardLight, SoftLight, GrainExtract, GrainMerge, and two modes that had no name, Overlay2 (29) and AlphaDiff (30). Formulas measured on TVPaint's own renders, at most 4/255 off.

### Fixed
- Overlay rendered with another formula (the one of Overlay2); Screen, Add, Replace and Copy were wrong on semi-transparent pixels or below 100 % opacity.
- The layers blend into the project background, like TVPaint, instead of being laid on it at the end: modes other than Color were wrong where nothing covers the background. Erase uncovers the background.

### Changed
- An unknown blending mode is shown as `unknown (number)` by the C too, instead of `?`.

## 0.7.0 — 2026-12-17

### Added
- Shade blending mode: the layer darkens what is below by its alpha × opacity, its colour ignored, like TVPaint (measured on a production frame: mean error 0.5/255). It was rendered as Color, with a warning. Render and player.

### Fixed
- Python render: layer opacity read from the file's byte (/255) instead of the rounded percent shown by `info`, like the C; renders of layers whose opacity is not a whole percent were off by up to one level.

## 0.6.1 — 2026-12-13

### Changed
- The Mac binary (`opentvp-macos`) is signed with a Developer ID and notarized by Apple: macOS no longer blocks it on first run, the `xattr -d com.apple.quarantine` step is gone.

## 0.6.0 — 2026-12-08

### Added
- `opentvp-play` plays video files (`.mov`, `.mp4`…) when ffmpeg is found, among the `.tvpp` files: for example the animatic of the shots around a shot not drawn yet. Each video is one clip, at its own frame rate, with its sound; its frames are decoded by ffmpeg at the preview resolution. Ctrl+I shows its codec, size, frame rate and length.
- A sound file not found at its path nor next to the `.tvpp` is looked for by its folders: when the project moved to another disk or studio with the same folders under a new root (`c:/projects/FILM/exports/…` linked, the `.tvpp` now in `x:/FILM/anim/`: found in `x:/FILM/exports/…`). The end of the sound's path is tried under each folder above the `.tvpp`, the longest first; `info` says where it was found (`resolved`, `resolved_by` in the JSON). `info`, `render --sound`, the player.

### Fixed
- Files whose pixels are stored in A R G B order instead of B G R A rendered white, or nearly so: render, layer export and the player now read the clip's channel layout (`DPEL` chunk). Seen in production files; an unknown layout is read as B G R A, with a warning.

### Changed
- `opentvp-play`: a click on the picture closes the help (F1) or the information (Ctrl+I), like Esc.

## 0.5.1 — 2026-11-25

### Added
- A sound file not found at its path (often an absolute path from another machine) is looked for next to the `.tvpp`, under the same name, and used with a message: `info`, `render --sound`, the player. `opentvp info` says where it was found (`resolved` in the JSON).
- `opentvp-play`: when a sound track of the current clip cannot be loaded (file not found, format not supported without ffmpeg, file ffmpeg cannot decode), the sound button turns red and a short message says why the first time the clip is shown; Ctrl+I lists each track not loaded, in red, with where its file was looked for, muted tracks whose file is not found included.

## 0.5.0 — 2026-11-24

### Added
- `opentvp info` lists the sound tracks of the project and of each clip: file path (flagged when not found), offset, volume, mute and fades, as text and in the JSON (`sound`). TVPaint does not store the audio in the `.tvpp`, only the path of each file.
- Sound export: `opentvp render --sound` (and `opentvp_render.py --sound`) writes the mix of the clip's sound tracks as a 48 kHz stereo 24-bit WAV, the duration of the rendered frames (offset, volume, mute and fades as in TVPaint's movie export, to the sample). `--sound-map OLD=NEW` rewrites the path of the sound files. Also standalone in Python: `opentvp_sound.py`.
- Sound files other than WAV (MP3, AAC / M4A, AIFF, FLAC, MOV with PCM or AAC sound…) are decoded by ffmpeg when it is found: `--ffmpeg PATH`, otherwise the PATH, otherwise next to the executable (next to `opentvp_sound.py` in Python). Optional: WAV files are still read directly, and without ffmpeg the other files are reported and skipped. Same for the player.
- `--project-sound` (with `--sound`) also mixes the project's sound tracks, which TVPaint leaves out of a clip's export; the visible clips are placed one after the other on the project timeline, hidden ones left out, as in TVPaint's project export. The player always plays them.
- `opentvp-play` plays the clips' sound tracks, in sync with the picture (in / out loop, clip to clip); **M** turns sound off and on; the sound button in the bar opens a panel with the volume, Mute and **Scrub sound** (each frame shown while paused or scrubbing plays its own sound, one frame long); volume and scrub are remembered. Windows: waveOut; Linux: ALSA loaded at run time.
- The build disables FMA contraction (`-ffp-contract=off`), so that C and Python compute the same floating-point results on every platform.

### Changed
- License: public domain (CC0 1.0) instead of the GPL v3 or later. Releases up to 0.4.0 stay available under the GPL.

## 0.4.0 — 2026-11-20

### Added
- `opentvp-play`, a separate player for Windows and Linux (X11): plays every clip of one or more `.tvpp` files through the camera, rendered in the background.
  - Timeline per clip with in / out points, clip selection and extension (Ctrl / Ctrl + Shift + arrows), clips hidden in TVPaint shown on demand (H).
  - Keyframes shown under the timeline with Shift held, snapping and keyframe-to-keyframe stepping.
  - Scrubbing by dragging on the picture; Alt + drag shows a frame ruler.
  - Whole canvas view with the camera frame (C, `--canvas`), half / full preview resolution (remembered), luminance display (L), fullscreen.
  - Drag and drop of `.tvpp` files (replace or append), empty start window waiting for files.
  - Copy of the current frame to the clipboard (Ctrl + C), file information (Ctrl + I), shortcuts (F1).
- GitHub release workflow, alongside the GitLab one.

### Changed
- The project is now named opentvp: `tvpp_info.py` / `tvpp_render.py` became `opentvp_info.py` / `opentvp_render.py`.
- Documentation and messages in English (`docs/USAGE.md`, `docs/LAYER_EXPORT.md`).

## 0.3.0 — 2026-10-21

First version: reads TVPaint Animation 11 `.tvpp` files without TVPaint.
- `opentvp info`: structure (resolution, frame rate, clips, layers, camera), as text or JSON.
- `opentvp render`: final render through the camera (position, zoom, rotation, motion blur).
- `opentvp render --layers [--keyframes]`: per-layer export, plus an exposure JSON.
- Single C executable for Windows, macOS (universal) and Linux (static), and a Python reference implementation with identical outputs.

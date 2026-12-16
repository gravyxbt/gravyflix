# Gravyflix

A private, self-hosted media library for your home network. A Linux or Apple Silicon Mac server stores
movies and TV episodes; a BrightScript/SceneGraph Roku app and a mobile-friendly
web remote browse and play them. The phone controls a configured Google Cast/Vizio
receiver; movie bytes travel from the server to the TV.

## Features

- Cinematic Roku and web home screens with artwork, genre shelves and TV seasons.
- Automatic title summaries and principal cast on movie, series and episode pages.
  See [title metadata](docs/title-metadata.md) for matching and DVD-order behavior.
- Up to six household profiles, each with Continue Watching, Resume and Start over across Roku and Cast.
- HTTP byte-range streaming and codec-aware direct play, remuxing and conversion.
- Automatic public-source artwork matching with a review queue for ambiguous titles.
- Embedded/local subtitles, optional OpenSubtitles downloads and timing alignment.
- Intro skipping, movie credits detection, Up Next and bounded episode/movie autoplay.
- Next-episode preparation using a disk-budgeted conversion cache.
- Local management dashboard and playback diagnostics with downloadable reports.

This release uses FastAPI, SQLite and FFmpeg. It does not require TMDB credentials.
It is designed for a **trusted home LAN** and has no user login or Internet-facing
security boundary. Do not forward its port or expose its management dashboard publicly.

## Server setup

Requirements: Ubuntu/Linux with Python 3.11+, or Apple Silicon macOS 14+ with native
Python 3.13; FFmpeg and ffprobe on both. Node.js/npm are needed
for Roku compiler/browser development checks, not for running the Python backend.

Apple Silicon users: follow [macOS setup](docs/macos.md) for native Python, FFmpeg,
Mac network permissions and the optional login service. Windows and Intel Macs are
not supported by this setup yet.

On Linux, extract or clone the source into `~/gravyflix`, then:

```bash
cd ~/gravyflix
python3 -m venv .venv
.venv/bin/python -m pip install -r backend/requirements.txt
cp .env.example .env
command -v ffmpeg ffprobe
```

If venv is unavailable, install Ubuntu's matching `python3-venv` package or use
`uv venv .venv`. If FFmpeg is unavailable, install your distribution's `ffmpeg`
package. An optional project-local download is available through
`./scripts/setup-media-tools.sh` after installing backend dependencies.

Edit `.env` for your setup:

```dotenv
MOVIES_DIR=media/Movies
HOST=0.0.0.0
PORT=8080
CAST_HOST=
OPENSUBTITLES_API_KEY=
```

Leave `CAST_HOST` blank if you only use Roku. For Vizio/Cast, set it to the TV's
LAN IPv4 address. API keys and developer passwords belong in local configuration
or environment variables; never commit them. `.env` is intentionally ignored.

```bash
./scripts/start.sh
# In another terminal, after copying videos into media/Movies:
./scripts/scan.sh
curl http://localhost:8080/health
curl http://localhost:8080/api/movies
```

The scanner recurses through the library every five minutes by default. Artwork
matching runs in the background; ambiguous matches appear in Artwork review.
Use the server's LAN address from another device, including `http://YOUR_SERVER_LAN_IP:8080/health`.
A DHCP reservation can keep this address stable. Allow LAN traffic through your
firewall/VPN if needed; do not configure Internet port forwarding.

For a disposable sample, `./scripts/create-test-video.sh` creates a 12-second
H.264/AAC MP4 locally. Test videos and personal media are not distributed here.

## Manage and organize

Open `http://YOUR_SERVER_LAN_IP:8080/manage` for scans, artwork review, subtitles,
intro/credits status, settings, Roku downloads and Playback diagnostics. Settings
changes require a backend restart. The watch-and-cast page is at `/`.

Read [Organizing your media](docs/organizing-your-media.md) before importing a
library. Example: `Example Show/Season 1/Example Show.S01E02 - Episode Title.mkv`.
Local corrections belong in `config/*.json`; fictional templates are included as
`config/*.example.json`. These runtime correction files are ignored because they
can reveal personal library contents. Copy a template to its corresponding name
only when you need an override; the backend works without any override files.

## Roku setup

1. On the Roku remote press Home three times, Up twice, Right, Left, Right, Left,
   Right to open Developer Settings. Enable the installer, accept the terms and
   set a developer password. Note the Roku's IP address.
2. Open `http://ROKU_IP` on a computer on the same network. Sign in as `rokudev`
   using the password you created.
3. Open Gravyflix's dashboard at the **LAN server URL**, choose Setup & devices,
   and download the Roku ZIP. It is configured for the address used by the browser.
4. Upload it to the Roku Development Application Installer and select Install
   or Replace. Replacing the package updates the development app.
5. Launch the development app from Roku Home. Use Options (*) on the home screen
   to scan and refresh. A series' Resume action and its Continue Watching card
   resume the saved episode directly.

To package from the shell:

```bash
BACKEND_URL=http://YOUR_SERVER_LAN_IP:8080 make roku-package
```

`dist/my-media.zip` is the output. `roku/source/Config.brs` contains a documentation-only
address and must be overridden for a real installation. Generated packages can
contain your server address; they are ignored and should not be published.

Optional shell sideloading:

```bash
export ROKU_DEV_TARGET=YOUR_ROKU_IP
read -rsp 'Roku developer password: ' DEVPASSWORD; echo
export DEVPASSWORD
make roku-install
unset DEVPASSWORD
```

The top navigation includes Home, Movies, Shows, and Search. Search matches titles,
cast and genres locally as you type. Press Play/Pause to reach results. On a
highlighted card, OK opens details and Play/Pause starts or resumes playback.
Back returns to the same query and card. See [Roku search](docs/roku-search.md).
Movies and Shows jump directly to their library shelves. Back
from a title or series returns to the same row and card without reloading the
library. Progress refreshes in the background without moving your selection.
Press Options (*) on the home screen to explicitly scan and refresh.

Press Play/Pause on any shelf to use the featured title's primary action. Press
Left on the first card of any shelf or Up from the first shelf to reach the
featured buttons. Choose **Details**
or **Episodes** to browse without starting playback. On a title page, use Left
and Right to choose **Play** or **Resume**, **Start over** when available, and
**More info** for the full synopsis and original file details. Scroll with Up
and Down, then press OK or Back to close. Press Options (*) on the title page
to choose a playback mode. The checkmark identifies the current setting.

### Roku playback controls

| Remote | During a movie or episode |
| --- | --- |
| OK or Play/Pause | Pause or resume. OK also confirms a seek, Skip intro or Up next when that action is visible. |
| Up | Show progress for five seconds during playback. While paused, hide or restore the bar and any pending seek preview. Resuming with the bar hidden keeps the original time. |
| Down | Open **Subtitles** while playing or paused. Use Up and Down to browse, OK to select and Left or Back to cancel. |
| Left, Right | While paused, preview ten seconds back or forward. Hold to move faster. OK or Play/Pause plays from the new time. Back cancels. During playback these keys use Roku's timeline. |
| Rewind, Fast Forward, Replay | Use Roku's built-in playback controls. The app's progress bar yields to the native timeline. |
| Options (*) | Open Roku's system caption controls. |
| Back | Cancel a seek preview, close the subtitle panel, cancel Up next or return to the title page. |

With captions enabled, the pause bar moves to the top, even while Roku is
still finding subtitle tracks. It shows elapsed time, total duration, time
left and a playhead once the runtime is known. Until Roku reports the duration,
seeking uses its built-in controls. If seeking is disabled, the bar hides
the Seek hint and still shows your place. An episode also shows the series and
chapter. Up next returns when you close the controls. If the video finishes
with the countdown still hidden, the app returns to the title page.
Changing a subtitle track leaves the playback position alone.
**Roku captions** sets the caption mode for the whole device. Choosing a
language while captions are off highlights **On** and waits for confirmation.
Inside Subtitles, Right opens the caption settings row and Left goes back.
See [subtitle availability and conversion](docs/subtitles.md).

### Roku assets

The Roku package includes its fonts, controls and fallback artwork. To redraw
the controls and gradient masks after a design change, install `rsvg-convert`
and run `python3 scripts/create-roku-ui-assets.py`. The optional
[Blender scene generator](scripts/render-roku-backgrounds.py) recreates the three
film-strip PNGs and an editable scene in `dist/roku-art` for review. Neither tool
is needed to build the channel.

View Roku logs with `telnet ROKU_IP 8085` or `nc ROKU_IP 8085` on the LAN. Do not
share raw logs without reviewing titles, URLs and network information.

## Android, iPhone/iPad and Vizio/Cast

Set `CAST_HOST` to the receiver's address, restart the backend, and open the server
URL in Chrome on Android, or Safari/Chrome on iPhone or iPad. Keep the device on
the same home Wi-Fi as the server and TV. No mobile app installation is required.
Select a title and Play on TV. The phone or tablet acts as the remote;
its screen does not play the movie. The TV may need Internet access to launch
Google's hosted receiver even though media stays on the LAN. Only one configured
Cast receiver is supported initially; multiple Roku clients can use the server.

Casting is handled by the Gravyflix server, so the mobile browser does not need
a Google Cast extension or browser Cast support. The web interface is intended
to support iOS; physical iPhone/iPad playback-control testing is still pending.

History is separate for each profile and follows that profile across devices.
Choose **Who’s watching?** at startup; select your name in Roku’s top navigation
or the browser header to switch. **Manage profiles** lets you rename profiles and
choose an avatar. Existing history is preserved under **Home**. See the
[Profiles guide](docs/profiles.md). Progress saves about every 15 seconds and on
state changes. Continue Watching points to unfinished regular episodes, not extras.
See [Playback and history](docs/playback.md) for conversion and diagnostics limits.

## Optional background service

On macOS, use the optional [login service](docs/macos.md#optional-login-service).
The Linux user-level systemd unit assumes `~/gravyflix`; adjust its two paths if
installed elsewhere. Install it only after foreground playback works:

```bash
mkdir -p ~/.config/systemd/user
cp services/roku-media-server.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now roku-media-server.service
journalctl --user -u roku-media-server.service -n 100 --no-pager
```

Stop the foreground server first so only one process binds port 8080. This user
service normally follows your login session; boot-before-login requires separate
systemd user-session configuration.

## Development and checks

```bash
./scripts/setup.sh                 # Includes test dependencies
npm ci                            # Optional Roku/browser tooling
make test
make roku-test-ui
make public-audit
```

Backend tests use isolated temporary libraries and mocked metadata providers;
FFmpeg integration tests exercise actual codecs and Range responses. Roku tests
cover syntax, XML/assets, resume routing, controls and autoplay policy. Physical
Roku/Vizio testing is still required for device-specific decoding and remote behavior.

For browser tests, install Playwright's Chromium (`npx playwright install chromium`),
run a localhost test server with `--lifespan off` as described in
[Server dashboard](docs/server-dashboard.md), then run the web/dashboard test scripts.

## Publishing this project

Use this clean source tree rather than an existing live-server folder or backup.
Read [Publishing safely](docs/publishing.md) and run the publication audit before
committing or uploading. Runtime data, video files, API keys, screenshots, Roku
ZIPs and old Git history are excluded from this distribution.

Third-party font notices are retained in `roku/fonts/LICENSE.txt`; see
[Third-party assets](THIRD_PARTY_NOTICES.md). Gravyflix is available under the [MIT license](LICENSE).

Automatic local conversion of embedded DVD subtitles is described in
[Automatic subtitles](docs/subtitles.md). New rips are processed in the background;
no manual extraction or OpenSubtitles download allowance is needed for local OCR.

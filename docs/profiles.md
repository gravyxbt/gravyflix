# Profiles

Each person can keep a different episode and resume position, even when two devices watch the same show at the same time. A profile owns its Continue Watching list, completion flags and watch history. The library, artwork, subtitles, media files and prepared playback cache stay shared. Up to six profiles are supported.

## Choose and switch

**Roku:** the app opens with “Who’s watching?” and highlights the last profile used on that Roku. Choose a card with OK. To switch later, move up to the top navigation, then right to your profile name. Back cancels switching and restores the existing menu.

Choose **Add profile** to enter a name. **Manage profiles** lets you select a profile and edit its name. While managing, highlight a profile and press Options to cycle its avatar. Choose Done or Back to return to choosing who is watching. Names can contain up to 20 visible characters.

**Phone or desktop browser:** choose a profile at startup. The header avatar opens the chooser again. Add profile asks for a name and one of six avatar styles; Manage profiles edits either. The browser remembers the last profile locally so it is highlighted next time. Mobile browsers, including iOS Safari and Android Chrome, use the same interface.

Changing the browser’s profile does not change the owner of a title already playing on the Cast receiver. The remote shows “Watching as …” for that TV session. Starting another title deliberately uses the newly selected profile. Autoplay retains the original playback profile. Roku switches are available while browsing, after leaving playback.

## Upgrade and data preservation

At server startup the database migrates the existing history into profile 1, named **Home**. Every old history row, timestamp, source signature and session owner version is preserved. You can rename Home without changing its ID or history. New profiles start with empty history. Repeated startups do not repeat the migration.

Install the new Roku ZIP on each Roku and refresh the web page. Older Roku packages and API clients that omit a profile continue to use Home (profile 1). An updated client creates playback sessions with an explicit profile ID. A session’s profile is immutable; sequence checks and newer-session ownership are scoped to the same profile and media file.

Before a manual deployment, stop the service and take a consistent SQLite backup with SQLite’s backup API. Restoring pre-profile code also requires restoring its matching pre-migration database; keep both together.

## API

- `GET /api/profiles` lists ID, name and avatar.
- `POST /api/profiles` creates a profile; `PUT /api/profiles/{id}` edits it. Send `{ "name": "Alex", "avatar": "ocean" }` and `X-Media-Control: 1` or `X-Media-Client: roku`.
- `GET /api/library/browse`, `/api/history` and `/api/cast/history` take `X-Media-Profile: 2`.
- Roku session creation and Cast play take `profile_id` in their JSON body.
- Avatar IDs: ember, ocean, iris, forest, sunset, slate. Assets are local and bounded in size.

These are household convenience profiles, not accounts or an access-control boundary. There are no passwords, PINs, age restrictions or separate libraries. Anyone on the LAN with Gravyflix access can select a profile. Profile deletion and parental controls are intentionally deferred. Personal names and history live in the ignored SQLite database, never in the source release.

## Verification

Backend tests cover legacy preservation, repeated migration, independent concurrent sessions on the same episode, completion and series continuation, Cast preparation/autoplay ownership, input validation and profile limits. Roku tests cover clearing old caches, detaching old catalog observers, ignoring another profile’s late history acknowledgment and Back behavior. `scripts/test-profiles.cjs` exercises the browser chooser, creation/editing, avatars, remembered focus, mobile layout and profile-specific Cast launches. The chooser and native voice keyboard still need physical Roku validation.

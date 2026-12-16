#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
./scripts/check-roku.sh
python3 scripts/validate-roku-ui.py

# brs can return zero after a BrightScript STOP. Require the suite's last
# success marker as well as a clean process exit, and retain errors on failure.
check_suite() {
    local marker="$1" output
    shift
    if ! output="$(./node_modules/.bin/brs --root tests/roku "$@" 2>&1)"; then
        printf '%s\n' "$output" >&2
        return 1
    fi
    printf '%s\n' "$output"
    [[ "$output" == *"PASS: $marker"* && "$output" != *"FAIL:"* ]]
}

src=roku/source
ui=roku/components
check_suite "Home data adapter" "$src/HomeData.brs" tests/roku/home-data.brs
player=("$src/PlayerData.brs" "$src/SubtitleMenuData.brs" "$ui/MediaVideo.brs" "$ui/IntroControls.brs" "$ui/PlayerControls.brs" "$ui/SeekControls.brs" "$ui/CaptionControls.brs")
check_suite "Video controls" "${player[@]}" tests/roku/video-controls.brs
check_suite "Subtitle menu tracks" "$src/SubtitleMenuData.brs" tests/roku/subtitle-menu-data.brs
check_suite "Player menu" "$src/CinemaText.brs" "$ui/controls/PlayerMenu.brs" tests/roku/player-menu.brs
check_suite "Player overlay" "${player[@]}" tests/roku/player-overlay.brs
check_suite "Playback mode menu" "$src/PlayerData.brs" "$ui/MainScene.brs" tests/roku/playback-menu.brs
check_suite "Transport bar" "$src/PlayerData.brs" "$src/CinemaText.brs" "$ui/controls/TransportBar.brs" tests/roku/transport-bar.brs
check_suite "Autoplay policy and controller" "$src/AutoplayData.brs" "$ui/AutoplayController.brs" "$ui/HistoryController.brs" "$ui/PrefetchController.brs" tests/roku/autoplay.brs
check_suite "Subtitle availability labels" "$src/SubtitleLabels.brs" tests/roku/subtitle-labels.brs
check_suite "Home resume actions" "$src/HomeActions.brs" "$src/HomeData.brs" "$src/CinemaText.brs" "$ui/home/HomeView.brs" tests/roku/home-actions.brs
check_suite "Library return navigation" "$src/ProgressData.brs" "$ui/MainScene.brs" tests/roku/library-return.brs
check_suite "Top navigation" "$src/CinemaText.brs" "$ui/home/TopNavigation.brs" tests/roku/top-navigation.brs
check_suite "Title page presentation" "$src/HomeData.brs" "$src/TitleData.brs" tests/roku/title-data.brs
check_suite "Row selection events" "$ui/home/MediaRows.brs" tests/roku/row-selection.brs
check_suite "Search data matching" "$src/HomeData.brs" "$src/SearchData.brs" tests/roku/search-data.brs
check_suite "Search navigation and cache updates" "$src/HomeData.brs" "$src/HomeActions.brs" "$src/SearchData.brs" "$src/SearchLayout.brs" "$src/CinemaText.brs" "$ui/search/SearchView.brs" tests/roku/search-view.brs
check_suite "Search keyboard layout" "$src/HomeData.brs" "$src/SearchLayout.brs" tests/roku/search-layout.brs
check_suite "Next-up Back dismissal" "$src/HomeData.brs" "$src/CinemaText.brs" "$src/AutoplayData.brs" "$ui/NextUpOverlay.brs" tests/roku/next-up-back.brs
check_suite "Playback exit and autoplay cancellation" "$src/CinemaText.brs" "$ui/MainScene.brs" tests/roku/playback-exit.brs
check_suite "History save acknowledgements" "$src/HomeData.brs" "$src/TitleData.brs" "$ui/TitleView.brs" "$ui/HistoryController.brs" tests/roku/history-save.brs
check_suite "Library progress deltas" "$src/ProgressData.brs" tests/roku/library-progress.brs
check_suite "Profile switching and cache isolation" "$ui/ProfileController.brs" tests/roku/profiles.brs
check_suite "Profile picker navigation" "$src/ProfileData.brs" "$ui/profiles/ProfilePicker.brs" tests/roku/profile-picker.brs
check_suite "Series browser" "$src/HomeData.brs" "$src/TitleData.brs" "$src/SubtitleLabels.brs" "$src/CinemaText.brs" "$ui/ShowBrowser.brs" tests/roku/show-browser.brs
check_suite "Hero actions and artwork" "$src/HomeActions.brs" "$src/HomeData.brs" "$src/TitleData.brs" "$src/CinemaText.brs" "$ui/home/HeroPanel.brs" tests/roku/hero-panel.brs
check_suite "Movie card recycling" "$src/CinemaText.brs" "$ui/home/MovieCard.brs" tests/roku/movie-card.brs
check_suite "Episode row" "$src/CinemaText.brs" "$ui/series/EpisodeRow.brs" tests/roku/episode-row.brs
check_suite "Cinema button focus" "$ui/controls/CinemaButton.brs" tests/roku/cinema-button.brs
check_suite "Title focus and artwork" "$src/CinemaText.brs" "$src/HomeData.brs" "$src/TitleData.brs" "$ui/TitleView.brs" "$ui/HistoryController.brs" tests/roku/title-view.brs

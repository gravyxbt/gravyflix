sub Main()
    m.fallback = "pkg:/images/hero-fallback.png"
    m.front = {id:"artA", uri:m.fallback}
    m.back = {id:"artB", uri:"", loadStatus:"loading"}
    m.playAction = {SetFocus:takeFocus}
    m.detailsAction = {SetFocus:takeFocus, HasFocus:hasFocus, focused:false}
    m.title = {font:{}, isTextEllipsized:false}
    for each id in ["copy", "kind", "metadata", "description", "message", "portrait", "posterFrame", "fadeOut", "fadeIn", "timer", "fade"]
        m[id] = {}
    end for
    m.fading = false
    m.pending = ""
    film = {id:1, kind:"movie", title:"My Film", poster_url:"portrait-a", genres:["Drama"]}
    m.top = {playRequested:0, detailsRequested:0, exitUp:0, exitDown:0, notice:"", content:MoviePresentation(film)}
    onContent()
    check(m.playAction.text = "Play" and m.playAction.icon = "play" and m.detailsAction.text = "Details", "Film actions use icons independently of their labels")
    check(m.timer.control = "start" and m.portrait.uri = invalid, "The debounced loader also applies to portrait-only titles")
    requestArt()
    check(m.portrait.uri = "portrait-a" and not m.posterFrame.visible, "Loading portraits stay hidden")
    m.portrait.loadStatus = "ready"
    onPortraitLoaded()
    check(m.posterFrame.visible, "A ready portrait appears over the local backdrop")
    focusAction()
    check(m.playAction.focused, "Primary action receives initial focus")
    check(onKeyEvent("right", true) and m.detailsAction.focused, "Right reaches Details")
    onDetails()
    check(m.top.detailsRequested = 1 and m.top.playRequested = 0, "Details emits only a title request")
    check(not onKeyEvent("OK", true) and not onKeyEvent("left", false), "Native buttons own OK and key-up is ignored")
    check(onKeyEvent("left", true) and onKeyEvent("up", true) and onKeyEvent("down", true), "Horizontal and vertical navigation work")
    check(m.top.exitUp = 1 and m.top.exitDown = 1 and not onKeyEvent("back", true), "Back is not trapped")

    m.top.content = MoviePresentation({id:4, kind:"movie", title:"WONDER WOMAN 1984"})
    onContent()
    check(m.title.font.size = 44 and m.title.maxLines = 1, "A large heading can never occupy the synopsis")
    m.title.isTextEllipsized = true
    m.top.content = MoviePresentation({id:5, kind:"movie", title:"WWWWWWWWWWWWWWWWWW"})
    onContent()
    check(m.title.font.size = 33 and m.title.maxLines = 2 and m.title.text = m.top.content.title, "An unexpectedly wide heading reflows at the smaller size")
    m.title.isTextEllipsized = false
    m.top.content = MoviePresentation({id:8, kind:"movie", title:"Широкий экран"})
    onContent()
    check(m.title.font.size = 52 and m.title.maxLines = 1, "Large type stays bounded before late measurement")
    m.title.isTextEllipsized = true
    m.fading = true
    requestArt()
    check(m.title.maxLines = 2 and m.title.font.size = 33 and m.title.text = "Широкий экран", "A deferred measurement can reflow the newest title even during an existing fade")
    m.fading = false
    m.top.content = MoviePresentation({id:7, kind:"movie", title:"The Last Transmission from the Observatory at the Edge of the World"})
    onContent()
    check(m.title.font.size = 29 and m.title.maxLines = 2, "A very long title gets two smaller lines")
    m.title.isTextEllipsized = false
    for each name in ["Night Service", "Pale Orbit"]
        m.top.content = MoviePresentation({id:6, kind:"movie", title:name})
        onContent()
        requestArt()
        check(m.title.font.size = 52 and m.title.maxLines = 1, "Short titles return to full size after wrapping")
    end for

    summary = "A lighthouse keeper breaks twenty years of silence when an unmarked boat drifts into the fjord. His daughter is the first person to see inside."
    series = {id:"series", kind:"show", title:"A very long series title", description:summary, continue_watching:true,
        hero_url:"wide-a", resume_episode:{id:5, season_number:3, episode_number:2, resume_position:0}}
    m.top.content = MoviePresentation(series)
    onContent()
    check(m.description.text = summary and m.description.ellipsizeOnBoundary, "The label receives the entire synopsis and can wrap at word boundaries")
    m.top.content.description = "灯台守が静寂を破るとき、海から一隻の船が現れる。"
    onContent()
    check(m.description.text = m.top.content.description and not m.description.ellipsizeOnBoundary, "Scripts without spaces keep native character wrapping")
    m.top.content.description = summary + " " + summary
    onContent()
    check(m.description.text = m.top.content.description and m.description.ellipsizeOnBoundary, "Reusing the hero restores whole-word truncation for longer text")
    check(not m.posterFrame.visible and m.title.font.size = 33, "Stale posters clear immediately and long titles get two lines")
    check(m.playAction.variant = "regular" and m.detailsAction.translation[0] = 296, "Next Episode and Episodes have separate space")
    check(m.detailsAction.text = "Episodes" and m.detailsAction.visible, "A resumable series leaves the season browser reachable")
    m.top.content.movieData.resume_episode = invalid
    m.playAction.focused = false
    m.detailsAction.focused = true
    refreshAction()
    check(m.playAction.focused and not m.detailsAction.visible and not onKeyEvent("right", true), "A disappearing secondary action restores focus")
    check(m.playAction.icon = "list" and m.playAction.text = "Episodes", "Unwatched series opens the browser")
    onPlay()
    check(m.top.playRequested = 1, "The primary action emits one command")

    requestArt()
    m.top.content = MoviePresentation({id:2, kind:"movie", title:"B", backdrop_url:"wide-b", poster_url:"portrait-b"})
    onContent()
    m.back.loadStatus = "ready"
    onArtLoaded()
    check(not m.fading and m.title.text = "B", "An abandoned request cannot replace the new selection")
    requestArt()
    onArtLoaded()
    check(m.fading and m.fadeIn.fieldToInterp = "artB.opacity", "The selected banner crossfades only once ready")
    m.fade.state = "stopped"
    onFadeState()
    check(m.front.uri = "wide-b" and m.back.uri = "" and m.portrait.uri = "", "The previous art and unused portrait are released")

    m.top.content = MoviePresentation({id:3,kind:"movie",title:"C",backdrop_url:"offline",poster_url:"portrait-c"})
    onContent()
    requestArt()
    m.back.loadStatus = "failed"
    onArtLoaded()
    check(m.back.uri = m.fallback and m.wanted = m.fallback, "Broken widescreen art falls back without stretching the poster")
    m.back.loadStatus = "ready"
    onArtLoaded()
    onFadeState()
    check(m.portrait.uri = "portrait-c", "Failed wide art can still use the matching portrait")
    m.portrait.loadStatus = "failed"
    onPortraitLoaded()
    check(not m.posterFrame.visible, "No orphaned frame when both images fail")
    print "PASS: Hero actions and artwork"
end sub

sub takeFocus(value as boolean)
    m.focused = value
end sub
function hasFocus() as boolean
    return m.focused
end function
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub

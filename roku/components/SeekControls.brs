' A paused movie can be scrubbed without moving the decoder or writing history.
' Fast forward, rewind, replay and every active native timeline stay with Roku.
sub resetSeekPreview()
    m.seekTarget = invalid
    ' A different key can dismiss the preview before the direction is
    ' released. Keep its remaining repeats and release with this handler.
    m.seekRepeats = 0
end sub

function stepPausedTimeline(key as string) as boolean
    if m.top.state <> "paused" or m.subtitleMenu.visible then return false
    if m.top.enableTrickPlay <> true then return false
    if not m.top.enableUI and not m.pauseOwnsUI then return false
    ' A metadata runtime may be approximate. Only seek within a runtime
    ' confirmed by the player, leaving unknown durations to the native UI.
    duration = m.top.duration
    if duration = invalid or duration <= 1 or m.top.position = invalid then return false
    if m.top.enableUI
        m.pauseOwnsUI = true
        m.top.enableUI = false
    end if
    if m.cleanFrame
        m.cleanFrame = false
        refreshPlayerControls()
    end if
    if m.seekTarget = invalid then m.seekTarget = Int(m.top.position)
    if m.seekKey <> key then m.seekRepeats = 0
    m.seekKey = key
    m.seekRepeats++
    amount = 10
    if m.seekRepeats > 5 then amount = 30
    if m.seekRepeats > 12 then amount = 60
    if key = "left" then amount = -amount
    m.seekTarget = BoundedSeek(m.seekTarget + amount, duration)
    ' At either edge or directly over the origin, Resume is still accurate.
    if m.seekTarget = Int(m.top.position) then m.seekTarget = invalid
    updatePlayerProgress()
    return true
end function

sub finishSeekStep()
    m.seekKey = ""
    moved = m.seekRepeats > 0
    m.seekRepeats = 0
    ' Reversing back to the paused time changes OK from Play here to Resume.
    ' Read the active state once on release, including that change of action.
    if moved and m.transportBar.visible then announceTransport(true)
end sub

sub announceSeekPreview()
    if m.seekTarget = invalid or m.playerGuide = invalid or m.cleanFrame then return
    m.playerGuide.Say("Seek to " + PlayerClock(m.seekTarget) + ". OK to play here. Back to cancel.", true, false)
end sub

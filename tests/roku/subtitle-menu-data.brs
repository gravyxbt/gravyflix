sub Main()
    check(SubtitleMenuTracks(invalid, invalid).Count() = 0, "Missing tracks never add a synthetic Off choice")
    check(SubtitleMenuTracks("bad", {}).Count() = 0, "Invalid containers are safe")
    bad = [invalid, false, 2, "filename.srt", [], {}, {Track:"audio"}, {TrackName:7}, {TrackName:" "}, {TrackName:"off"}]
    url = "https://example.test/Film/EN.srt?sig=CaseSensitive"
    supplied = [{Language:"eng",Description:"English (SDH)",TrackName:url},{TrackName:url}]
    choices = SubtitleMenuTracks(bad, supplied)
    check(choices.Count() = 1 and choices[0].id = url, "No usable device tracks falls back to exact sideloaded identifiers")
    check(choices[0].label = "English · SDH", "Server description supplies the accessibility qualifier")
    check(supplied[0].Description = "English (SDH)" and supplied.Count() = 2, "Caller metadata is untouched")

    tracks = [
        {TrackName:"mkv/english1",Language:"eng",Description:"English"}
        {TrackName:"mkv/english1",Language:"spa"}
        {TrackName:"webvtt/1",Language:"en",Description:"Director's Commentary"}
        {TrackName:"webvtt/2",Language:"en-US",Description:"English (FORCED)"}
        {TrackName:"ism/4",Language:"ENG",Description:"English (SDH)"}
        {TrackName:"dvb/nor"}
        {TrackName:"dvb/fre_sdh"}
        {TrackName:"eia608/1",Language:"es",HasAccessibilityCaption:true}
        {TrackName:"dash/1",Language:"fra",HasAccessibilitySign:true}
        {TrackName:"dash/2",Language:"deu",HasAccessibilityDescription:true,HasAccessibilityCaption:true}
    ]
    choices = SubtitleMenuTracks(tracks, supplied)
    check(choices.Count() = 9, "The native list is authoritative and repeated IDs are omitted")
    check(choices[0].id = "mkv/english1" and choices[0].label = "English", "Preserve first occurrence and source order")
    check(choices[1].label = "English · Commentary", "Distinguish commentary from dialogue")
    check(choices[2].label = "English · Forced", "Recognize regional language codes and forced tracks")
    check(choices[3].label = "English · SDH", "Do not merge different English subtitle roles")
    check(choices[4].label = "Norwegian" and choices[5].label = "French · SDH", "DVB language and SDH markers")
    check(choices[6].label = "Spanish · CC", "A caption flag identifies closed captions")
    check(choices[7].label = "French · Sign language", "A sign language track remains distinguishable")
    check(choices[8].label = "German · SDH", "Sound descriptions avoid a redundant CC suffix")

    choices = SubtitleMenuTracks([
        {TrackName:url,Language:"eng",Description:url}
        {TrackName:LCase(url),Language:"eng",Description:"Private film name.srt"}
        {TrackName:"mkv/123",Language:"und",Description:"C:\Private\file"}
        {TrackName:"mkv/124",Language:123,Description:[],HasAccessibilityCaption:"true",HasAccessibilityDescription:[],HasAccessibilitySign:{}}
        {TrackName:"mkv/125",Language:"swa",Description:"Kiswahili"}
    ],invalid)
    check(choices.Count() = 5 and choices[0].id <> choices[1].id, "Case-sensitive URLs stay distinct")
    check(choices[0].label = "English · Track 1" and choices[1].label = "English · Track 2", "Number duplicate names without exposing files")
    check(choices[2].label = "Unknown language · Track 1" and choices[3].label = "Unknown language · Track 2", "Unknown or malformed details cannot leak paths")
    check(choices[4].label = "Kiswahili", "Preserve a human-readable description when the language is unknown")
    choices = SubtitleMenuTracks([
        {TrackName:"mkv/1",Language:"eng",Description:"Folder/title.srt (FORCED)"}
        {TrackName:"mkv/2",Language:"eng",Description:"Filename.ass (SDH)"}
        {TrackName:"mkv/3",Language:"und",Description:"English · Track 1"}
        {TrackName:"mkv/4",Language:"en"}
        {TrackName:"mkv/5",Language:"eng"}
    ],[])
    check(choices[0].label = "English · Forced" and choices[1].label = "English · SDH", "Keep server flags while hiding filenames")
    check(choices[2].label <> choices[3].label and choices[3].label <> choices[4].label, "Generated track numbers cannot collide with supplied descriptions")
    choices = SubtitleMenuTracks([
        {TrackName:"eia608/2"}
        {TrackName:"mkv/br",Language:"por",Description:"Portuguese (Brazil)"}
        {TrackName:"mkv/pt",Language:"pt",Description:"Portuguese (Portugal)"}
    ],[])
    check(choices[0].label = "Closed captions 2", "An unlabeled embedded caption channel has a readable name")
    check(choices[1].label = "Portuguese (Brazil)" and choices[2].label = "Portuguese (Portugal)", "Region names beat arbitrary numbering")
    print "PASS: Subtitle menu tracks"
end sub

sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub

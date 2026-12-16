sub Main()
    movie = {description:"A story about a family.",cast:["Star One","Star Two"]}
    check(TitleSummary(movie) = "A story about a family.", "Movie synopsis is presented")
    check(TitleCast(movie) = "Starring: Star One, Star Two", "Short principal cast list")
    check(TitleSummary({}) = "Summary not available yet.", "Missing data has a friendly fallback")
    check(TitleCast({}) = "", "No invented cast for missing metadata")
    check(TitleSummary({kind:"episode",description:"Series story",description_scope:"series"}) = "Series overview: Series story", "Fallback is not misrepresented as an episode summary")
    check(TitleCast({kind:"episode",cast_scope:"series",cast:["Star"]}) = "Series cast: Star", "Episode uses an honest series cast label")
    check(Len(TitleSummary(movie, 15)) <= 16, "Long synopsis is bounded for TV layout")
    film = {title:"Between · Worlds",year:2025,duration:7200,genres:["Drama","","Music","Thriller"]}
    check(TitleHeading(film).name = film.title, "Movie titles keep their punctuation")
    check(TitleFacts(film, MoviePresentation(film), "") = "2025  ·  2h  ·  Drama  ·  Music", "Facts skip blank genres and fit two names")
    chapter = TitleHeading({kind:"episode",title:"Episodes 3–4 · Arrival",show_title:"North",season_number:1,episode_number:3,episode_end:4})
    check(chapter.name = "Arrival" and chapter.chapter = "Season 1  ·  Episodes 3–4" and chapter.context = "NORTH", "Double episode numbers appear just once")
    chapter = TitleHeading({kind:"episode",title:"Episode 5",season_number:0,episode_number:5})
    check(chapter.chapter = "Specials" and chapter.name = "Episode 5", "Unnamed specials avoid duplicate numbers and dangling separators")
    chapter = TitleHeading({kind:"episode",title:"Inside the Studio",section_title:"Extras",season_number:-1})
    check(chapter.name = "Inside the Studio" and chapter.chapter = "Extras", "Original extra titles survive")
    check(not TitleProgress({duration:120,resume_position:15}).canResume, "First 15 seconds are not resumable")
    check(not TitleProgress({duration:120,resume_position:90}).canResume, "Last 30 seconds are not resumable")
    check(TitleProgress({duration:120,resume_position:89}).remaining = "1m left", "Remaining time rounds up")
    check(TitleProgress({resume_position:125}).remaining = "", "Unknown length never invents a remaining time")
    check(not TitleProgress({duration:600,resume_position:300,completed:true}).canResume, "Completed movies cannot resume")
    check(TitleSourceLine({}) = "", "Unknown format never claims a resolution or codec")
    check(TitleSourceLine({width:1920,height:1080,video_codec:"h264",audio_codec:"aac",audio_channels:2}) = "Original file  ·  1920 × 1080  ·  H.264  ·  AAC stereo", "Original media is identified separately from playback")
    errorLines = PlaybackFailureText("Details" + Chr(10) + "from" + Chr(10) + "the device", -5).Split(Chr(10))
    check(errorLines[0] = "Playback failed (-5)" and Left(errorLines[1], 17) = "Press OK to retry", "Error code and remedy precede long diagnostics")
    check(Instr(1, PlaybackFailureText("Timeout"), "playback options") > 0, "Preparation errors include the playback mode shortcut")
    print "PASS: Title page presentation"
end sub
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub

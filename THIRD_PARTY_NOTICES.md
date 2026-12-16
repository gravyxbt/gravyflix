# Third-party notices

The bundled DejaVu Sans fonts retain their original license in
`roku/fonts/LICENSE.txt`. That license applies independently of the project's
source-code license.

The Roku interface also bundles static weights of
[Outfit](https://github.com/google/fonts/tree/main/ofl/outfit) and
[DM Sans](https://github.com/google/fonts/tree/main/ofl/dmsans), distributed under
the SIL Open Font License 1.1. See [Outfit's notice](roku/fonts/OFL-Outfit.txt)
and [DM Sans's notice](roku/fonts/OFL-DMSans.txt) for the respective copyright
and license terms.

The included logo/channel icons and fallback/gradient images are Gravyflix branding
and UI assets. Downloaded movie/show posters, screenshots from a personal media
library, subtitles and video files are not included. Runtime downloads retain any
rights and terms of their respective sources; they are not part of this source release.

Python and npm dependencies are referenced by requirements/lockfiles and are not
vendored. Their individual licenses continue to apply when installed. This project
uses FFmpeg as an external program; an optional tool download is not included here.

Embedded DVD subtitle decoding uses PyAV (BSD-3-Clause). PyAV binary wheels
include FFmpeg libraries and their own dependency notices; those upstream
licenses apply independently of Gravyflix’s MIT license. Neither the wheels
nor generated subtitle assets are vendored in this repository.

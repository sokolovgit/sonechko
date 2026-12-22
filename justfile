# Everything that can be done with Sonechko. Run `just` to list it.

sim := env("SONECHKO_SIM", "iPhone 17")
# Outside ~/Documents, because macOS stops the simulator from reading apps in there.
build := env("SONECHKO_BUILD", home_directory() / "Library/Developer/Xcode/DerivedData/Sonechko-just")
bundle := "dev.sonechko.game"
app := "project/app"
packages := "project/packages"
resources := app / "Sonechko/Resources"
studio := packages / "SonechkoWorld/.build/release/studio"

default:
    @just --list

# Rules, content and story tests, then the content check
test:
    cd {{packages}}/Hearth && swift test -c release
    cd {{packages}}/SonechkoWorld && swift test -c release
    just check

# Find mistakes in the content
check: studio
    {{studio}} check

# Let the bot play the whole game a few times and print the pacing
sim games="12": studio
    {{studio}} sim {{games}}

# Let a bot spend afternoons at the old wall and print who finishes and how long it takes
wall games="400": studio
    {{studio}} wall {{games}}

# Draw a contact sheet: just art /tmp/a.png cloth sew cat people icons
art out *what: studio
    {{studio}} art {{out}} {{what}}

# Draw a furnished room (0 to 4) or `all`: just room /tmp/r.png 2
room out which="all" done="9" style="0": studio
    {{studio}} home {{out}} {{which}} {{done}} {{style}}

# Draw the closed house from outside, at a stage of the story (0 to 4): just front /tmp/f.png 3 night roof=2.10 name=The_Nest
front out stage="4" *look: studio
    {{studio}} front {{out}} {{stage}} {{look}}

# Draw a full random board, to judge the art where it's used: just board /tmp/b.png 3
board out number="1": studio
    {{studio}} board {{out}} {{number}}

[private]
studio:
    @cd {{packages}}/SonechkoWorld && swift build -c release --product studio 2>&1 | grep -E "error|warning: unused" || true

# Render the music into the app and listen to it. Fails if something is loud, harsh, worn out or wrong
music: studio
    {{studio}} music {{resources}}/Music
    {{studio}} music-check {{resources}}/Music

# Draw the tunes of a theme, or a whole recording: just roll /tmp/r.png kitchen, just roll /tmp/r.png kitchen-1
roll out what="": studio
    {{studio}} roll {{out}} {{what}}

# Copy the private notes into the app
notes:
    mkdir -p {{resources}}/Private
    @if [ -f private/notes.json ]; then jq -e 'type == "array" and length == 5' private/notes.json > /dev/null && cp private/notes.json {{resources}}/Private/notes.json && echo "notes copied"; else echo "no private/notes.json, placeholders will show"; fi
    @if grep -qF '[' {{resources}}/Private/notes.json 2>/dev/null && jq -e 'any(.[]; test("\\[.*\\]"))' {{resources}}/Private/notes.json > /dev/null; then echo "⚠️  NOT READY TO GIFT: private/notes.json still has a [placeholder] in it"; fi

[private]
assets: notes
    @[ -f {{resources}}/Music/small-hours-4.m4a ] || just music

# Build for the simulator
build: assets
    xcodebuild -project {{app}}/Sonechko.xcodeproj -scheme Sonechko -configuration Release -destination "platform=iOS Simulator,name={{sim}}" -derivedDataPath {{build}} CODE_SIGNING_ALLOWED=NO -quiet build

# Build and start in the simulator. `just run fresh` starts a new game
run how="": build
    xcrun simctl boot "{{sim}}" 2>/dev/null || true
    open -a Simulator
    @[ "{{how}}" != fresh ] || xcrun simctl uninstall "{{sim}}" {{bundle}} 2>/dev/null || true
    xcrun simctl install "{{sim}}" {{build}}/Build/Products/Release-iphonesimulator/Sonechko.app
    xcrun simctl launch --terminate-running-process "{{sim}}" {{bundle}}

# Drive the running app and print its state: just do "scene 2 6" "go board" "auto 20"
[positional-arguments]
do *commands:
    @project/scripts/remote.sh "{{sim}}" "$@"

# Let the bot play up to a part of a chapter and open that game in the running app: just play 3 2
play chapter part seed="5": studio
    {{studio}} play {{chapter}} {{part}} {{build}}/played.json {{seed}}
    @project/scripts/remote.sh "{{sim}}" skip "load {{build}}/played.json"

# Copy the play diary from the connected iPhone into private/diaries and print what it says. `just diary sim` takes it from the simulator
diary from="phone": studio
    project/scripts/diary.sh {{from}} "{{sim}}"

# Draw the board at a moment of a recorded session: just replay private/diaries/session-….jsonl 12:30 /tmp/board.png
replay file moment out: studio
    {{studio}} replay {{file}} {{moment}} {{out}}

# Photograph every screen into a folder
shots folder="/tmp/sonechko-shots":
    project/scripts/shots.sh "{{sim}}" {{folder}}

# Play the first minutes with real touches
touch: assets
    xcodebuild test -project {{app}}/Sonechko.xcodeproj -scheme Sonechko -destination "platform=iOS Simulator,name={{sim}}" -derivedDataPath {{build}} CODE_SIGNING_ALLOWED=NO -quiet

# Build and install on the connected iPhone
install: assets
    project/scripts/install.sh

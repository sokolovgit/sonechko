# Everything that can be done with Sonechko. Run `just` to list it.

sim := env("SONECHKO_SIM", "iPhone 17")
# Outside ~/Documents, because macOS stops the simulator from reading apps in there.
build := home_directory() / "Library/Developer/Xcode/DerivedData/Sonechko-just"
bundle := "dev.sonechko.game"
studio := "Packages/SonechkoWorld/.build/release/studio"

default:
    @just --list

# Rules, content and story tests, then the content check
test:
    cd Packages/Hearth && swift test -c release
    cd Packages/SonechkoWorld && swift test -c release
    just check

# Find mistakes in the content
check: studio
    {{studio}} check

# Let the bot play the whole game a few times and print the pacing
sim games="12": studio
    {{studio}} sim {{games}}

# Draw a contact sheet: just art /tmp/a.png cloth sew cat people icons
art out *what: studio
    {{studio}} art {{out}} {{what}}

# Draw a furnished room (0 to 4) or `all`: just room /tmp/r.png 2
room out which="all" done="9" style="0": studio
    {{studio}} home {{out}} {{which}} {{done}} {{style}}

[private]
studio:
    @cd Packages/SonechkoWorld && swift build -c release --product studio 2>&1 | grep -E "error|warning: unused" || true

# Render the music into the app
music: studio
    mkdir -p App/Sonechko/Resources/Music
    {{studio}} music App/Sonechko/Resources/Music

# Copy the private notes into the app
notes:
    mkdir -p App/Sonechko/Resources/Private
    @if [ -f private/notes.json ]; then jq -e 'type == "array" and length == 5' private/notes.json > /dev/null && cp private/notes.json App/Sonechko/Resources/Private/notes.json && echo "notes copied"; else echo "no private/notes.json, placeholders will show"; fi
    @if grep -qF '[' App/Sonechko/Resources/Private/notes.json 2>/dev/null && jq -e 'any(.[]; test("\\[.*\\]"))' App/Sonechko/Resources/Private/notes.json > /dev/null; then echo "⚠️  NOT READY TO GIFT: private/notes.json still has a [placeholder] in it"; fi

[private]
assets: notes
    @[ -f App/Sonechko/Resources/Music/home.m4a ] || just music

# Build for the simulator
build: assets
    xcodebuild -project App/Sonechko.xcodeproj -scheme Sonechko -configuration Release -destination "platform=iOS Simulator,name={{sim}}" -derivedDataPath {{build}} CODE_SIGNING_ALLOWED=NO -quiet build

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
    @scripts/remote.sh "{{sim}}" "$@"

# Photograph every screen into a folder
shots folder="/tmp/sonechko-shots":
    scripts/shots.sh "{{sim}}" {{folder}}

# Play the first minutes with real touches
touch: assets
    xcodebuild test -project App/Sonechko.xcodeproj -scheme Sonechko -destination "platform=iOS Simulator,name={{sim}}" -derivedDataPath {{build}} CODE_SIGNING_ALLOWED=NO -quiet

# Build and install on the connected iPhone
install: assets
    scripts/install.sh

#!/bin/zsh
# Builds FxGrip and copies it, with BEFoundation, into this repository's Frameworks folder.
# The examples link and embed the frameworks from there.
#
#   Scripts/build-fxgrip.sh                     uses ../FxGrip
#   FXGRIP_DIR=/path/to/FxGrip Scripts/build-fxgrip.sh
#   Scripts/build-fxgrip.sh --ports             also builds what Ports/Ports.xcodeproj links
set -euo pipefail

root=${0:A:h:h}
fxgrip=${FXGRIP_DIR:-$root/../FxGrip}
frameworks=$root/Frameworks
build=$root/build/FxGrip

if [[ ! -d $fxgrip/FxGrip.xcodeproj ]]; then
	print -u2 "FxGrip is not at $fxgrip. Set FXGRIP_DIR to your FxGrip checkout."
	exit 1
fi
fxgrip=${fxgrip:A}

targets=(-target FxGrip)
if [[ ${1:-} == --ports ]]; then
	targets+=(-target FxGripAEAdapter -target FxGripOfxAdapter -target FxPlugStub)
fi

xcodebuild -quiet -project "$fxgrip/FxGrip.xcodeproj" $targets -configuration Release \
	ONLY_ACTIVE_ARCH=NO SYMROOT="$build/Products" OBJROOT="$build/Intermediates" build

mkdir -p "$frameworks"
rsync -a --delete "$build/Products/Release/FxGrip.framework/" "$frameworks/FxGrip.framework/"
rsync -a --delete "$fxgrip/Frameworks/BEFoundation.framework/" "$frameworks/BEFoundation.framework/"
if [[ ${1:-} == --ports ]]; then
	mkdir -p "$frameworks/Stub"
	cp "$build/Products/Release/libFxGripAEAdapter.a" "$build/Products/Release/libFxGripOfxAdapter.a" "$frameworks/"
	rsync -a --delete "$build/Products/Release/FxPlugStub/FxPlug.framework/" "$frameworks/Stub/FxPlug.framework/"
fi
print "FxGrip and BEFoundation are in $frameworks"

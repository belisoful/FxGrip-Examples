#!/bin/zsh
# Copies the example files that FxGrip leaves unchanged from your copy of Apple's FxPlug SDK examples.
# This repository does not hold them. The examples need them to build.
#
#   Scripts/add-apple-files.sh "/Volumes/FxPlug SDK/Examples"
#
# The list is for the FxPlug 4.3.5 examples. A file that already exists stays as it is.
set -euo pipefail

root=${0:A:h:h}
examples=${1:-}

if [[ -z $examples || ! -d $examples/FxBrightness ]]; then
	print -u2 "Usage: Scripts/add-apple-files.sh <the Examples folder of the FxPlug 4.3.5 SDK>"
	exit 1
fi

copied=0
missing=0
while IFS= read -r file; do
	if [[ -e $root/$file ]]; then
		continue
	fi
	# Xcode writes its workspace files itself, and a copy of the examples may come without them.
	if [[ ! -e $examples/$file && $file == */project.xcworkspace/* ]]; then
		continue
	fi
	if [[ ! -e $examples/$file ]]; then
		print -u2 "Not in the SDK examples: $file"
		missing=$((missing + 1))
		continue
	fi
	mkdir -p "$root/${file:h}"
	cp -p "$examples/$file" "$root/$file"
	copied=$((copied + 1))
done < "$root/Scripts/apple-files.txt"

print "Copied $copied files."
if (( missing > 0 )); then
	print -u2 "$missing files are missing."
	exit 1
fi

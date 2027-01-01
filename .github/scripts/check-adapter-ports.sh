#!/bin/zsh
# Compiles the source of every Adapter port without FxGrip's framework or Apple's FxPlug SDK. Checks
# the code only: nothing is linked.
#
#   FXGRIP_DIR=/path/to/FxGrip .github/scripts/check-adapter-ports.sh
set -uo pipefail

root=${0:A:h:h:h}
fxgrip=${FXGRIP_DIR:-$root/../FxGrip}
cd $root

check() {
	local file=$1 adapter=FxGripOfxAdapter
	if [[ $file == Ports/AEGrip/* ]]; then
		adapter=FxGripAEAdapter
	fi
	xcrun clang++ -fsyntax-only -Werror -std=c++20 -mmacosx-version-min=14.0 \
		-I$fxgrip/$adapter/bridge/include -I$fxgrip/$adapter/include \
		-I$fxgrip/$adapter/external/metal-cpp -I$fxgrip/$adapter/external/slang-prelude \
		-IPorts/OfxGrip/Adapter/Common $file || print "$file" >> $failures
}

failures=$(mktemp)
files=(Ports/*/Adapter/**/*.cpp)
jobs=$(sysctl -n hw.activecpu)
running=()
for file in $files; do
	check $file &
	running+=($!)
	if (( $#running >= jobs )); then
		wait $running
		running=()
	fi
done
wait

failed=$(wc -l < $failures)
print "Compiled $(( $#files - failed )) of $#files files."
if (( failed > 0 )); then
	print "Failed:"
	cat $failures
	exit 1
fi

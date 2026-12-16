#!/bin/bash
# Tests for "kirkshell titlebars" with the part for apps' own minimize and
# maximize buttons (plugins/minimize): where builds go, so that an update
# loads the new one without logging out, and what happens after Hyprland
# updates. With a pretend compiler and Hyprland.
#   bash tests/titlebars-test.sh

here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
checks=0
failed=0

check() {   # check WHAT EXPECTED ACTUAL
    checks=$((checks + 1))
    if [ "$2" != "$3" ]; then
        failed=$((failed + 1))
        printf 'FAIL: %s\n  expected: %s\n  got:      %s\n' "$1" "$2" "$3"
    fi
}

# A copy of Kirkshell (the script finds the plugin's source next to itself)
mkdir -p "$tmp/ks/bin" "$tmp/ks/plugins/minimize" "$tmp/bin"
cp "$here/bin/kirkshell-titlebars" "$tmp/ks/bin/"
echo '// version 1' >"$tmp/ks/plugins/minimize/main.cpp"
tool=$tmp/ks/bin/kirkshell-titlebars

export XDG_STATE_HOME=$tmp/state XDG_CACHE_HOME=$tmp/cache XDG_CONFIG_HOME=$tmp/config PRETEND=$tmp/pretend
export KIRKSHELL_HYPRLAND_PC=$tmp/hyprland.pc KIRKSHELL_HYPRLAND_VERSION_H=$tmp/version.h
export PATH=$tmp/bin:$PATH QUIET=1
mkdir -p "$PRETEND"
dir=$XDG_STATE_HOME/kirkshell/plugins

# Hyprland, its development files, and a compiler that writes what it is
# asked to (or fails, with $PRETEND/fail)
printf '#!/bin/sh\n' >"$tmp/bin/Hyprland"
hyprland() { printf 'Name: hyprland\nVersion: %s\n' "$1" >"$KIRKSHELL_HYPRLAND_PC"; }
hyprland 0.57.2
echo '#define GIT_COMMIT_HASH "c0ffee"' >"$KIRKSHELL_HYPRLAND_VERSION_H"
cat >"$tmp/bin/g++" <<'EOF'
#!/bin/bash
[ -e "$PRETEND/fail" ] && { echo "main.cpp:1: error: pretend" >&2; exit 1; }
while [ $# -gt 0 ]; do
    [ "$1" = -o ] && { printf 'ELF built from %s\n' "$(cat "$PRETEND/source" 2>/dev/null)" >"$2"; shift; }
    shift
done
EOF
printf '#!/bin/sh\necho -I/pretend\n' >"$tmp/bin/pkg-config"
printf '#!/bin/sh\necho "$*" >>"$PRETEND/hyprctl"\n' >"$tmp/bin/hyprctl"
printf '#!/bin/sh\n' >"$tmp/bin/notify-send"
chmod +x "$tmp/bin/"*

source_id() { sha256sum <"$tmp/ks/plugins/minimize/main.cpp" | cut -c1-16; }
files() { (cd "$dir" 2>/dev/null && find . -maxdepth 1 -name 'minimize*' ! -name '*.log' | sed 's|^\./||' | sort | paste -sd ' '); }
new_source() { echo "// version $1" >"$tmp/ks/plugins/minimize/main.cpp"; echo "$1" >"$PRETEND/source"; }

# A first build
check "not built yet" "Apps' own minimize and maximize buttons: not built yet; run: kirkshell titlebars build" \
    "$("$tool" status minimize)"
new_source 1
"$tool" build minimize
check "build: done" 0 "$?"
one=$(source_id)
check "the build is named after its source" "minimize-$one.so minimize.version" "$(files)"
check "what it was built for" "0.57.2|c0ffee $(stat -Lc '%s-%Y' "$tmp/bin/Hyprland")|source $one" \
    "$(paste -sd '|' "$dir/minimize.version")"
check "ready" "Apps' own minimize and maximize buttons: ready" "$("$tool" status minimize)"
"$tool" build minimize
check "built already: the same files" "minimize-$one.so minimize.version" "$(files)"

# A Kirkshell update changes the plugin: a new file, so Hyprland loads it
# as it reloads its settings; the one it may still have loaded is put aside
new_source 2
two=$(source_id)
check "an update: out of date" "Apps' own minimize and maximize buttons: built for another version; run: kirkshell titlebars build" \
    "$("$tool" status minimize)"
"$tool" build minimize
check "an update: a new file, the old one put aside" "minimize-$two.so minimize-old.so minimize.version" "$(files)"
check "an update: that file is the new build" "ELF built from 2" "$(cat "$dir/minimize-$two.so")"
check "an update: the old one is the one before" "ELF built from 1" "$(cat "$dir/minimize-old.so")"
check "an update: the new source is noted" "source $two" "$(sed -n 3p "$dir/minimize.version")"

# The build fails: what there was stays
new_source 3
touch "$PRETEND/fail"
"$tool" build minimize 2>/dev/null
check "a failed build says so" 1 "$?"
check "a failed build leaves the files" "minimize-$two.so minimize-old.so minimize.version" "$(files)"
check "a failed build leaves the version" "source $two" "$(sed -n 3p "$dir/minimize.version")"
rm -f "$PRETEND/fail"

# A build from before the files were named after their source
mv -f "$dir/minimize-$two.so" "$dir/minimize.so"
mv -f "$dir/minimize-old.so" "$tmp/ignored.so"
"$tmp/ks/bin/kirkshell-titlebars" check
check "an older build for this Hyprland is kept at login" "minimize.so minimize.version" "$(files)"
three=$(source_id)
"$tool" build minimize
check "an older build is put aside for the new one" "minimize-$three.so minimize-old.so minimize.version" "$(files)"
check "that is the older build" "ELF built from 2" "$(cat "$dir/minimize-old.so")"

# Built again from the same source: the same file, nothing put aside
mv -f "$dir/minimize-old.so" "$tmp/ignored.so"
"$tool" rebuild minimize
check "rebuilt: the same file" "minimize-$three.so minimize.version" "$(files)"

# Hyprland updated: at login the build for the old one is put aside (it
# would not load), and built again in the session
"$tool" check
check "check: built for this Hyprland, kept" "minimize-$three.so minimize.version" "$(files)"
hyprland 0.58.0
check "Hyprland updated: out of date" "Apps' own minimize and maximize buttons: built for another version; run: kirkshell titlebars build" \
    "$("$tool" status minimize)"
"$tool" check
check "check: says so" 1 "$?"
check "check: a build for another Hyprland is put aside" "minimize-$three.so minimize.version.old" "$(files)"
check "then not built" "Apps' own minimize and maximize buttons: not built yet; run: kirkshell titlebars build" \
    "$("$tool" status minimize)"
echo '{ "titleBars": false }' | install -D /dev/stdin "$XDG_CONFIG_HOME/kirkshell/settings.json"
"$tool" session
check "in the session: built again" "Apps' own minimize and maximize buttons: ready" "$("$tool" status minimize)"
check "and Hyprland reloads its settings, so it loads it" "reload" "$(tail -n 1 "$PRETEND/hyprctl" 2>/dev/null)"
check "for the new Hyprland" "0.58.0" "$(head -n 1 "$dir/minimize.version")"

echo "$checks checks, $failed failed"
[ "$failed" -eq 0 ]

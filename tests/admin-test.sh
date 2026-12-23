#!/bin/bash
# Tests for share/kirkshell-admin (what Kirkshell Settings changes as root:
# languages, automatic login, printing, accounts), on a pretend system in a folder with
# a pretend locale, locale-gen, pacman, systemctl, getent, useradd and chpasswd. The helper only works on
# a pretend system when it isn't root, so as root this runs it as "nobody".
#   bash tests/admin-test.sh

here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
# (everything below works inside this folder only)
case $tmp in /*/*) [ -d "$tmp" ] ;; *) false ;; esac || { echo "Could not make a temporary folder." >&2; exit 1; }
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

root=$tmp/root
log=$tmp/log
mkdir -p "$tmp/bin" "$root/usr/share/i18n" "$root/etc" "$root/usr/bin" "$root/var/lib/pacman"
cp "$here/share/kirkshell-admin" "$tmp/kirkshell-admin"

# locale -a: what is made (in $root/made); locale-gen: "made" from locale.gen
cat >"$tmp/bin/locale" <<'EOF'
#!/bin/bash
[ "$1" = -a ] || exit 1
cat "$KIRKSHELL_ADMIN_TEST_ROOT/made" 2>/dev/null
EOF
cat >"$tmp/bin/locale-gen" <<'EOF'
#!/bin/bash
echo "locale-gen" >>"$KIRKSHELL_ADMIN_TEST_LOG"
grep -v '^#' "$KIRKSHELL_ADMIN_TEST_ROOT/etc/locale.gen" | awk 'NF { n = $1; sub(/\.UTF-8/, ".utf8", n); print n }' >"$KIRKSHELL_ADMIN_TEST_ROOT/made"
EOF
# pacman: installed packages in $root/installed
cat >"$tmp/bin/pacman" <<'EOF'
#!/bin/bash
echo "pacman $*" >>"$KIRKSHELL_ADMIN_TEST_LOG"
case $1 in
    -Qq) grep -qx "$2" "$KIRKSHELL_ADMIN_TEST_ROOT/installed" ;;
    -S) [ -f "$KIRKSHELL_ADMIN_TEST_ROOT/offline" ] && exit 1
        shift; for p in "$@"; do case $p in -*) ;; *) echo "$p" >>"$KIRKSHELL_ADMIN_TEST_ROOT/installed" ;; esac; done ;;
    -D) ;;
esac
EOF
cat >"$tmp/bin/systemctl" <<'EOF'
#!/bin/bash
echo "systemctl $*" >>"$KIRKSHELL_ADMIN_TEST_LOG"
EOF
# getent: the pretend system's accounts; useradd adds one; chpasswd notes
# what it was given
cat >"$tmp/bin/getent" <<'EOF'
#!/bin/bash
case $1 in
    passwd) awk -F: -v k="$2" '$1 == k || $3 == k { print; found = 1; exit } END { exit !found }' "$KIRKSHELL_ADMIN_TEST_ROOT/etc/passwd" ;;
    group) awk -F: -v k="$2" '$1 == k { print; found = 1; exit } END { exit !found }' "$KIRKSHELL_ADMIN_TEST_ROOT/etc/group" ;;
    *) exit 2 ;;
esac
EOF
cat >"$tmp/bin/useradd" <<'EOF'
#!/bin/bash
echo "useradd $*" >>"$KIRKSHELL_ADMIN_TEST_LOG"
echo "${!#}:x:1500:1500::/home/${!#}:/bin/bash" >>"$KIRKSHELL_ADMIN_TEST_ROOT/etc/passwd"
EOF
cat >"$tmp/bin/chpasswd" <<'EOF'
#!/bin/bash
echo "chpasswd [$(cat)]" >>"$KIRKSHELL_ADMIN_TEST_LOG"
EOF
chmod +x "$tmp/bin/"* "$tmp/kirkshell-admin"

cat >"$root/usr/share/i18n/SUPPORTED" <<'EOF'
C.UTF-8 UTF-8
aa_ER UTF-8
de_DE.UTF-8 UTF-8
de_DE ISO-8859-1
en_GB.UTF-8 UTF-8
en_US.UTF-8 UTF-8
en_US ISO-8859-1
sr_RS@latin UTF-8
EOF
# Arch's: examples at the top, then every language turned off (with two
# spaces at the end), and the one turned on when the system was set up
locale_gen() {
    {
        printf '%s\n' "# Configuration file for locale-gen" "#" "#  Examples:" "#  en_US.UTF-8 UTF-8" \
            "#  de_DE ISO-8859-1" "#"
        printf '%s  \n' "#aa_ER UTF-8" "#de_DE.UTF-8 UTF-8" "#de_DE ISO-8859-1" "#en_US.UTF-8 UTF-8"
        printf '%s\n' "en_US.UTF-8 UTF-8"
    } >"$root/etc/locale.gen"
    chmod 644 "$root/etc/locale.gen"
    printf 'C\nC.utf8\nPOSIX\nen_US.utf8\n' >"$root/made"
}

# its accounts: the one running the helper (nobody, when this runs as root),
# a person, and system ones
me=$(if [ "$(id -u)" = 0 ]; then echo nobody; else id -un; fi)
me_uid=$(if [ "$(id -u)" = 0 ]; then echo 65534; else id -u; fi)
alice_uid=1100
[ "$me_uid" != 1100 ] || alice_uid=1101
cat >"$root/etc/passwd" <<EOF
root:x:0:0::/root:/bin/bash
daemon:x:2:2::/:/usr/bin/nologin
alpm:x:946:946:Arch Linux Package Management:/:/usr/bin/nologin
alice:x:$alice_uid:$alice_uid:Alice:/home/alice:/bin/bash
nobody:x:65534:65534:Kernel Overflow User:/:/usr/bin/nologin
$([ "$me" = nobody ] || echo "$me:x:$me_uid:$me_uid::/home/$me:/bin/bash")
EOF
printf 'root:x:0:\nwheel:x:998:alice\nalice:x:1000:\ndocker:x:970:\n' >"$root/etc/group"

# admin ARGS...: run the helper on the pretend system; prints its output and
# exit code
# (as root: as $as_uid, nobody unless a test says)
as_uid=65534
admin() {
    local env=(KIRKSHELL_ADMIN_TEST_ROOT="$root" KIRKSHELL_ADMIN_TEST_LOG="$log" PATH="$tmp/bin:/usr/bin:/bin")
    if [ "$(id -u)" = 0 ]; then
        chown -R "$as_uid:$as_uid" "$tmp"
        setpriv --reuid="$as_uid" --regid="$as_uid" --clear-groups env -i "${env[@]}" "$tmp/kirkshell-admin" "$@" 2>&1
    else
        env -i "${env[@]}" "$tmp/kirkshell-admin" "$@" 2>&1
    fi
    echo "exit $?"
}
last() { tail -n 1 <<<"$1"; }
logged() { cat "$log" 2>/dev/null; : >"$log"; }
: >"$log"

# --- only as root, or on a pretend system (never tried as root here: that
# would change this computer)
if [ "$(id -u)" != 0 ]; then
    out=$(env -i PATH=/usr/bin:/bin "$tmp/kirkshell-admin" locale de_DE.UTF-8 2>&1; echo "exit $?")
    check "refuses to run when not root" "exit 1" "$(last "$out")"
fi
out=$(admin)
check "no command: usage" "exit 1" "$(last "$out")"
out=$(admin reboot)
check "unknown command refused" "exit 1" "$(last "$out")"

# --- languages
locale_gen
before=$(cat "$root/etc/locale.gen")
for bad in "" "de_DE" "de_DE.ISO-8859-1" "xx_YY.UTF-8" "../../etc/passwd" "de_DE.UTF-8 UTF-8" \
           'de_DE.UTF-8;touch /tmp/x' "-de_DE.UTF-8" "de_DE.UTF-8
en_US.UTF-8"; do
    out=$(admin locale "$bad")
    check "refuses language [$bad]" "exit 1" "$(last "$out")"
done
check "refused languages change nothing" "$before" "$(cat "$root/etc/locale.gen")"
out=$(admin locale)
check "refuses no language" "exit 1" "$(last "$out")"
check "nothing made for refused languages" "" "$(logged)"

out=$(admin locale de_DE.UTF-8)
check "German: done" "exit 0" "$(last "$out")"
check "German: its line turned on" "de_DE.UTF-8 UTF-8" "$(grep -x 'de_DE.UTF-8 UTF-8' "$root/etc/locale.gen")"
check "German: the old-style one stays off, as it was" "#de_DE ISO-8859-1  " "$(grep '^#de_DE ISO' "$root/etc/locale.gen")"
check "German: the examples stay as they are" "#  en_US.UTF-8 UTF-8" "$(grep -F '#  en_US.UTF-8' "$root/etc/locale.gen")"
check "German: same number of lines" "11" "$(wc -l <"$root/etc/locale.gen")"
check "German: made" "locale-gen" "$(logged)"
check "German: file stays readable by all" "644" "$(stat -c %a "$root/etc/locale.gen")"
check "German: no files left behind" "group locale.gen passwd" "$(ls "$root/etc" | tr "\n" " " | sed "s/ $//")"

out=$(admin locale de_DE.UTF-8)
check "German again: done" "exit 0" "$(last "$out")"
check "German again: nothing to make" "" "$(logged)"
check "German again: listed once" "1" "$(grep -c '^de_DE.UTF-8 UTF-8' "$root/etc/locale.gen")"

out=$(admin locale aa_ER en_GB.UTF-8 sr_RS@latin)
check "three at once: done" "exit 0" "$(last "$out")"
check "three at once: made once" "locale-gen" "$(logged)"
check "a UTF-8 language named without .UTF-8 turned on" "aa_ER UTF-8" "$(grep -x 'aa_ER UTF-8' "$root/etc/locale.gen")"
check "a language not in the file is added" "en_GB.UTF-8 UTF-8" "$(grep -x 'en_GB.UTF-8 UTF-8' "$root/etc/locale.gen")"
check "a language with a variant is added" "sr_RS@latin UTF-8" "$(grep -x 'sr_RS@latin UTF-8' "$root/etc/locale.gen")"
check "all of them are made" "aa_ER de_DE.utf8 en_GB.utf8 en_US.utf8 sr_RS@latin" "$(sort "$root/made" | grep -v -e '^C' -e POSIX | tr '\n' ' ' | sed 's/ $//')"

# made, but turned off in the file: turned on, nothing to make
locale_gen
echo "de_DE.utf8" >>"$root/made"
out=$(admin locale de_DE.UTF-8)
check "made already: done" "exit 0" "$(last "$out")"
check "made already: line turned on" "de_DE.UTF-8 UTF-8" "$(grep -x 'de_DE.UTF-8 UTF-8' "$root/etc/locale.gen")"
check "made already: locale-gen not run" "" "$(logged)"

# --- automatic login
out=$(admin autologin on)
check "no SDDM: refused" "exit 1" "$(last "$out")"
check "no SDDM: no file" "" "$(ls "$root/etc/sddm.conf.d" 2>/dev/null)"
printf '#!/bin/sh\n' >"$root/usr/bin/sddm"; chmod 755 "$root/usr/bin/sddm"
for bad in "" yes "root" "on off"; do
    out=$(admin autologin $bad)
    check "autologin [$bad] refused" "exit 1" "$(last "$out")"
done
out=$(admin autologin on)
check "autologin on: done" "exit 0" "$(last "$out")"
check "autologin on: logs in the person who asked, into Kirkshell" \
    "[Autologin]|User=$me|Session=kirkshell.desktop" "$(grep -v '^#' "$root/etc/sddm.conf.d/kirkshell-autologin.conf" | paste -sd '|')"
check "autologin on: readable by the login screen" "644" "$(stat -c %a "$root/etc/sddm.conf.d/kirkshell-autologin.conf")"
out=$(admin autologin off)
check "autologin off: done" "exit 0" "$(last "$out")"
check "autologin off: nobody" "[Autologin]|User=" "$(grep -v '^#' "$root/etc/sddm.conf.d/kirkshell-autologin.conf" | paste -sd '|')"
check "autologin off: no files left behind" "kirkshell-autologin.conf" "$(ls "$root/etc/sddm.conf.d")"
printf '[General]\nNumlock=on\n' >"$root/etc/sddm.conf"
out=$(admin autologin on)
check "sddm.conf without automatic login: done" "exit 0" "$(last "$out")"
printf '[General]\nNumlock=on\n\n[Autologin]\nUser=someone\n' >"$root/etc/sddm.conf"
out=$(admin autologin off)
check "automatic login in sddm.conf (read last): refused" "exit 1" "$(last "$out")"
check "automatic login in sddm.conf: says where" "1" "$(grep -c 'sddm.conf' <<<"$out")"

# --- printing
: >"$root/installed"
logged >/dev/null
out=$(admin printing)
check "printing: done" "exit 0" "$(last "$out")"
check "printing: installs CUPS and USB printer support, keeps them, turns them on" \
    "pacman -Qq cups|pacman -Qq ipp-usb|pacman -S --needed --noconfirm cups ipp-usb|pacman -D --asexplicit cups ipp-usb|systemctl enable --now cups.service avahi-daemon.service" \
    "$(logged | paste -sd '|')"
out=$(admin printing)
check "printing again: done" "exit 0" "$(last "$out")"
check "printing again: nothing installed" "0" "$(logged | grep -c 'pacman -S ')"
printf 'cups\n' >"$root/installed"
touch "$root/var/lib/pacman/db.lck"
out=$(admin printing)
check "printing while pacman runs: refused" "exit 1" "$(last "$out")"
check "printing while pacman runs: nothing installed" "0" "$(logged | grep -c 'pacman -S ')"
rm -f "$root/var/lib/pacman/db.lck"
touch "$root/offline"
out=$(admin printing)
check "printing offline: fails" "exit 1" "$(last "$out")"
check "printing offline: not turned on" "0" "$(logged | grep -c systemctl)"

# --- accounts
logged >/dev/null

# admin_in INPUT ARGS...: the helper, with INPUT on stdin
admin_in() {
    local input=$1
    shift
    printf '%s' "$input" >"$tmp/stdin"
    admin "$@" <"$tmp/stdin"
}

for bad in "" root daemon alpm nobody nosuch "Alice" "../alice" "alice bob" "-alice"; do
    out=$(admin_in $'secret\n' password "$bad")
    check "password for [$bad] refused" "exit 1" "$(last "$out")"
done
out=$(admin_in $'secret\n' password alice extra)
check "password: one account at a time" "exit 1" "$(last "$out")"
out=$(admin_in "" password alice)
check "password: none given, refused" "exit 1" "$(last "$out")"
out=$(admin_in $'\n' password alice)
check "password: empty, refused" "exit 1" "$(last "$out")"
check "refused passwords are not set" "" "$(logged)"
out=$(admin_in $'n3w pa:ss word\n' password alice)
check "password: done" "exit 0" "$(last "$out")"
check "password: given to chpasswd as it is" "chpasswd [alice:n3w pa:ss word]" "$(logged)"
out=$(admin_in 'no newline at the end' password alice)
check "password without a newline: done" "exit 0" "$(last "$out")"
check "password without a newline: all of it" "chpasswd [alice:no newline at the end]" "$(logged)"

# your own password: whoever runs it (as root, nobody first: not a person)
if [ "$(id -u)" = 0 ]; then
    out=$(admin_in $'secret\n' mypassword)
    check "mypassword as nobody refused" "exit 1" "$(last "$out")"
    as_uid=$alice_uid
    who=alice
else
    who=$me
fi
out=$(admin_in $'secret\n' mypassword alice)
check "mypassword: for nobody else" "exit 1" "$(last "$out")"
out=$(admin_in "" mypassword)
check "mypassword: none given, refused" "exit 1" "$(last "$out")"
check "refused own passwords are not set" "" "$(logged)"
uid=$(awk -F: -v n="$who" '$1 == n { print $3 }' "$root/etc/passwd")
if [ "$uid" -ge 1000 ] && [ "$uid" -lt 60000 ]; then
    out=$(admin_in $'my secret\n' mypassword)
    check "mypassword: done" "exit 0" "$(last "$out")"
    check "mypassword: for the one who asked" "chpasswd [$who:my secret]" "$(logged)"
else
    out=$(admin_in $'my secret\n' mypassword)
    check "mypassword from a system account ($who) refused" "exit 1" "$(last "$out")"
fi
as_uid=65534

for bad in "Bob" "1bob" "bob smith" "bob:x" "../bob" "-bob" "alice" "docker" "root" \
    "abcdefghijklmnopqrstuvwxyz0123456"; do
    out=$(admin_in $'pw\n' adduser "$bad" standard "Bob")
    check "adduser [$bad] refused" "exit 1" "$(last "$out")"
done
out=$(admin_in $'pw\n' adduser bob boss "Bob")
check "adduser: unknown kind refused" "exit 1" "$(last "$out")"
out=$(admin_in $'pw\n' adduser bob standard "Bob: the builder")
check "adduser: a : in the name refused" "exit 1" "$(last "$out")"
out=$(admin_in $'pw\n' adduser bob standard "Bob, Builder")
check "adduser: a , in the name refused" "exit 1" "$(last "$out")"
out=$(admin_in "" adduser bob standard "Bob")
check "adduser: no password refused" "exit 1" "$(last "$out")"
out=$(admin_in $'pw\n' adduser bob)
check "adduser: kind missing, refused" "exit 1" "$(last "$out")"
check "refused accounts are not added" "" "$(logged)"
out=$(admin_in $'b0b pass\n' adduser bob admin "Bob Builder")
check "adduser admin: done" "exit 0" "$(last "$out")"
check "adduser admin: in wheel, with a home folder, then the password" \
    "useradd -m -G wheel -c Bob Builder -- bob|chpasswd [bob:b0b pass]" "$(logged | paste -sd '|')"
out=$(admin_in $'pw2\n' adduser carol standard)
check "adduser standard without a name: done" "exit 0" "$(last "$out")"
check "adduser standard: not in wheel" "useradd -m -c  -- carol|chpasswd [carol:pw2]" "$(logged | paste -sd '|')"
out=$(admin_in $'pw\n' adduser bob standard "Bob")
check "adduser: one that is there already, refused" "exit 1" "$(last "$out")"

echo "$checks checks, $failed failed"
[ "$failed" = 0 ]

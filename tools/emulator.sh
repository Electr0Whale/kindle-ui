#!/usr/bin/env bash
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
cd "${EINK_DIR:-/opt/eink-emulator}"
machine=kui-dev
port=4222
if [ "${1:-}" = ref ]; then
    machine=kui-ref
    port=4122
    shift
fi
key=(-q -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i build/ssh/id_ed25519)
guest() { ssh -n "${key[@]}" -p "$port" root@127.0.0.1 "$@"; }
qmp() { python3 scripts/eink-qmp.py --machine "$machine" "$@"; }
case "${1:-}" in
    boot)
        display=(--headless)
        if [ "$machine" = kui-dev ]; then display=(--vnc 127.0.0.1:6); fi
        exec ./eink run "$machine" "${display[@]}" --serial-socket --qmp-socket --ssh-port "$port" --wifi-ssh-port "$((port+1))" --usb-adb-port "$((port+2))" ;;
    stop) guest sync && qmp quit ;;
    tap) shift; qmp tap "$@" ;;
    shot)
        folder=plugin
        if [ "$machine" = kui-ref ]; then folder=reference; fi
        qmp screendump "$root/$folder/$2.png" ;;
    books) scp -O "${key[@]}" -P "$port" -r "$root/fixtures" root@127.0.0.1:/mnt/us/documents/ ;;
    log) guest 'tail -n 60 /mnt/us/koreader/crash.log' ;;
    deploy)
        test "$machine" = kui-dev
        guest 'test -d /mnt/us/koreader/plugins'
        scp -O "${key[@]}" -P "$port" "$root/KindleUI-PW5.zip" root@127.0.0.1:/tmp/kindleui.zip
        guest 'cd /mnt/us/koreader/plugins && unzip -oq /tmp/kindleui.zip && rm /tmp/kindleui.zip && sync' ;;
    launch)
        test "$machine" = kui-dev
        guest 'cd /mnt/us/koreader && mount -i -o remount,exec /mnt/us && ./koreader.sh --framework_stop /mnt/us/documents' ;;
    viewer) exec websockify --web /usr/share/novnc 127.0.0.1:6086 127.0.0.1:5906 ;;
    *) echo 'emulator.sh [ref] boot|stop|books|deploy|launch|log|viewer|shot NAME|tap X Y' >&2; exit 2 ;;
esac

#!/bin/bash
# After resume, reconnect Xbox controllers. BlueZ does not re-arm its LE scan after a
# suspend, so the controller keeps advertising and nobody answers. An active scan plus
# an explicit connect works. Matches paired devices with Microsoft's USB vendor ID (045E)
# in the Modalias, so no MAC is hardcoded.

WINDOW=30   # seconds to keep trying; exits earlier as soon as the controller connects

xbox_macs() {
    bluetoothctl devices Paired | awk '{print $2}' | while read -r mac; do
        bluetoothctl info "$mac" | grep -qi 'Modalias: usb:v045E' && echo "$mac"
    done
}

macs=$(xbox_macs)
[ -z "$macs" ] && exit 0

echo "resumed, lid $(cat /proc/acpi/button/lid/*/state 2>/dev/null | awk '{print $2}')"
bluetoothctl --timeout "$WINDOW" scan le >/dev/null 2>&1 &
scan_pid=$!
trap 'kill $scan_pid 2>/dev/null' EXIT
sleep 3

while [ $SECONDS -lt "$WINDOW" ]; do
    for mac in $macs; do
        if bluetoothctl info "$mac" | grep -q 'Connected: yes'; then
            echo "$mac connected after $SECONDS s"
            exit 0
        fi
        out=$(timeout 10 bluetoothctl connect "$mac" 2>&1 | tail -1)
        rssi=$(bluetoothctl info "$mac" | grep -o 'RSSI: .*')
        echo "t=$SECONDS s: connect said '${out:-timed out}'; ${rssi:-not seen by scan}"
    done
    sleep 2
done
echo "gave up after $WINDOW s (controller not advertising?)"

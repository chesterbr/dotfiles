#!/bin/bash
# Keeps paired Xbox controllers connected while the machine is awake.
# BlueZ does not reconnect an Xbox (BLE) controller by itself on this machine: it never starts
# a connection when the controller advertises. So keep an LE scan running and connect any
# paired Xbox controller (Microsoft vendor ID 045E in the Modalias) as soon as it is seen.

GRACE=10   # seconds BlueZ gets to reconnect on its own before we step in
declare -A fails seen
last_reset=-1000
macs=""
refreshed=-1000

xbox_macs() {
    bluetoothctl devices Paired | awk '{print $2}' | while read -r mac; do
        bluetoothctl info "$mac" | grep -qi 'Modalias: usb:v045E' && echo "$mac"
    done
}

# The scan times out by itself, so restart it for as long as the service runs.
( while true; do bluetoothctl --timeout 60 scan le >/dev/null 2>&1; sleep 1; done ) &

while true; do
    if [ -z "$macs" ] || [ $((SECONDS - refreshed)) -ge 60 ]; then
        macs=$(xbox_macs)
        refreshed=$SECONDS
    fi
    for mac in $macs; do
        info=$(bluetoothctl info "$mac")
        if grep -q 'Connected: yes' <<<"$info"; then
            [ -n "${seen[$mac]:-}" ] && echo "$mac connected $((SECONDS - seen[$mac])) s after first seen (${fails[$mac]:-0} failed attempts)"
            unset "seen[$mac]"; fails[$mac]=0
            continue
        fi
        if ! grep -q 'RSSI:' <<<"$info"; then    # not advertising right now
            unset "seen[$mac]"; fails[$mac]=0
            continue
        fi
        rssi=$(grep -o 'RSSI: .*' <<<"$info")
        [ -z "${seen[$mac]:-}" ] && { seen[$mac]=$SECONDS; echo "$mac seen advertising ($rssi)"; }
        [ $((SECONDS - seen[$mac])) -lt "$GRACE" ] && continue
        out=$(timeout 10 bluetoothctl connect "$mac" 2>&1 | grep -E 'Connection successful|Failed' | tail -1)
        if bluetoothctl info "$mac" | grep -q 'Connected: yes'; then
            echo "$mac connected $((SECONDS - seen[$mac])) s after first seen (${fails[$mac]:-0} failed attempts)"
            unset "seen[$mac]"; fails[$mac]=0
        else
            fails[$mac]=$(( ${fails[$mac]:-0} + 1 ))
            [ "${fails[$mac]}" -le 3 ] && echo "$mac attempt ${fails[$mac]}: ${out:-timed out}"
            # Killing the client on timeout leaves BlueZ's attempt pending (later connects
            # then fail with InProgress): cancel it before retrying.
            timeout 5 bluetoothctl disconnect "$mac" >/dev/null 2>&1
            # After a couple of failures the adapter itself is stuck (no LE connection is
            # ever created); only a power cycle clears it. Rate-limited.
            if [ "${fails[$mac]}" -ge 2 ] && [ $((SECONDS - last_reset)) -ge 30 ]; then
                echo "$mac resetting the adapter (power off/on)"
                bluetoothctl power off >/dev/null 2>&1; sleep 1
                bluetoothctl power on >/dev/null 2>&1
                last_reset=$SECONDS
                sleep 2
            fi
            sleep 2
        fi
    done
    sleep 2
done

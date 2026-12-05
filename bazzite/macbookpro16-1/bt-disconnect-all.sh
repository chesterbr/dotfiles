#!/bin/sh
# Disconnect every connected Bluetooth device before sleep.
bluetoothctl devices Connected | awk '$1 == "Device" { print $2 }' | while read -r mac; do
    echo "Disconnecting $mac"
    bluetoothctl disconnect "$mac"
done

"""Check exact-device discovery without opening or pairing the sensor."""
import gi

gi.require_version("FPrint", "2.0")
gi.require_version("GUsb", "1.0")
from gi.repository import FPrint, GUsb

context = FPrint.Context()
for reader in context.get_devices():
    if reader.get_driver() != "synatlsmoc":
        continue
    usb = reader.get_property("fpi-usb-device")
    if isinstance(usb, GUsb.Device) and (usb.get_vid(), usb.get_pid()) == (0x06CB, 0x00F3):
        print("Tudor driver detected Synaptics 06cb:00f3.")
        break
else:
    raise SystemExit("Tudor driver did not detect Synaptics 06cb:00f3.")

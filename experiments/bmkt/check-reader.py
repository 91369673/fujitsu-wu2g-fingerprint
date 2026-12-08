"""Hardware smoke test for the Synaptics 06cb:00f3 libfprint patch."""
import gi

gi.require_version("FPrint", "2.0")
gi.require_version("GUsb", "1.0")
from gi.repository import FPrint, GUsb  # register USB device introspection

context = FPrint.Context()
for reader in context.get_devices():
    if reader.get_driver() != "synaptics":
        continue
    usb = reader.get_property("fpi-usb-device")
    if isinstance(usb, GUsb.Device) and (usb.get_vid(), usb.get_pid()) == (0x06CB, 0x00F3):
        reader.open_sync()
        reader.close_sync()
        print("Synaptics 06cb:00f3 detected, opened and closed.")
        break
else:
    raise SystemExit("libfprint did not detect Synaptics 06cb:00f3.")

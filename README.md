# Fujitsu LIFEBOOK WU2/G fingerprint reader

Driver development for the Synaptics USB reader `06cb:00f3` in the Fujitsu FMVWGU28. The isolated Tudor build detects this exact device on the test laptop. The read-only probe reports advanced security enabled and the sensor already provisioned. Fingerprint enrollment and verification are pending.

## Read the sensor version

Build with a C11 compiler and the libusb-1.0 development files. Run with access to the reader's USB device node.

```sh
probe_dir=$(mktemp -d)
cc -std=c11 -Wall -Wextra -Werror reader-version.c -lusb-1.0 -o "$probe_dir/reader-version"
"$probe_dir/reader-version"
```

Use this probe while the reader is idle. Sending the plaintext version command during an existing TLS session can close that session. The probe claims interface 0 and issues the version request used by libfprint. It prints the firmware version and product number. It neither reads fingerprints nor changes pairing or firmware.

## Results on the FMVWGU28

On 8 December 2026, the sensor returned firmware **10.1**, product **65**, on Omarchy kernel 7.3.6-11. The installed libfprint 1.94.100 did not enumerate the reader. A private test build with the USB ID added to the Synaptics BMKT driver reached the device. Its first fingerprint initialization command returned only the two-byte status **0x0401**. The driver could not initialize the reader.

The failed ID-only patch and its hardware smoke test are in `experiments/bmkt/` for reproducibility. Apply the patch against [libfprint v1.94.100](https://gitlab.freedesktop.org/libfprint/libfprint/-/tree/v1.94.100). Point LD_LIBRARY_PATH at the compiled library when running the smoke test with system Python, PyGObject and the FPrint 2.0 typelib. The patched library was tested outside the system login stack. This experiment is unsuitable for installation as a working driver.

## Build the Tudor driver and daemon

The [Tudor libfprint fork](https://github.com/vojtapl/libfprint/tree/6e8724c994f73b77b2561bb4fe7b4501aa52c6df) already lists this exact USB ID. The build script pins that revision and fprintd 1.94.5, and applies the [pairing persistence patch](https://github.com/d-maggipinto/dynabook-l50g-fingerprint-linux/tree/782098cd8bfa11ee6ae37335e8b2c87e48bbf628/patches) from the related Dynabook implementation. The daemon stores pairing state with mode 0600. The build verifies its three downloads and stages the runtime under a new build directory.

Install the usual Arch build tools, Meson, Ninja, glib2-devel, libgusb, OpenSSL development files, Cairo, gettext, systemd and polkit development files, then run `./build.sh` as an ordinary user. The final output gives the runtime directory. The build runs outside the login stack and does not install system files. For a discovery-only test run `LD_LIBRARY_PATH=/path/to/runtime /usr/bin/python check-discovery.py` with PyGObject and the distro FPrint and GUsb typelibs installed.

Pairing a previously provisioned sensor may invalidate another OS's enrollments. The discovery test stops before pairing. The first enrollment requires the matching daemon with persistent pairing storage.

The probe follows the [upstream Synaptics driver](https://gitlab.freedesktop.org/libfprint/libfprint/-/tree/v1.94.100/libfprint/drivers/synaptics). Local project code is LGPL-2.1-or-later. External components retain their respective licenses.

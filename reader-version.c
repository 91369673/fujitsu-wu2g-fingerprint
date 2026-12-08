// SPDX-License-Identifier: LGPL-2.1-or-later
#include <libusb-1.0/libusb.h>
#include <stdio.h>

static int query_version(libusb_device_handle *device)
{
    for (int attempt = 0; attempt < 2; attempt++) {
        unsigned char command = 1;
        unsigned char reply[40];
        int length = 0;
        int rc = libusb_bulk_transfer(device, 0x01, &command, 1, &length, 1000);
        if (rc < 0)
            return rc;
        if (length != 1)
            return LIBUSB_ERROR_IO;

        rc = libusb_bulk_transfer(device, 0x81, reply, sizeof(reply), &length, 1000);
        if (rc < 0)
            return rc;
        if (length < 2)
            return LIBUSB_ERROR_IO;
        unsigned status = reply[0] | (unsigned)reply[1] << 8;
        if (status) {
            fprintf(stderr, "Version query returned status 0x%04x\n", status);
            continue;
        }
        // The last required version field is at offset 27 in libfprint 1.94.100.
        if (length < 28)
            return LIBUSB_ERROR_IO;
        printf("Firmware %u.%u, product %u\n", reply[10], reply[11], reply[13]);
        if (length == 38) {
            printf("Tudor advanced security: %s, provisioned: %s\n",
                   (reply[24] & 1) ? "yes" : "no",
                   (reply[37] & 15) == 3 ? "yes" : "no");
        }
        return 0;
    }
    return LIBUSB_ERROR_IO;
}

int main(void)
{
    libusb_context *context = NULL;
    int rc = libusb_init(&context);
    if (rc < 0) {
        fprintf(stderr, "%s\n", libusb_error_name(rc));
        return 1;
    }
    libusb_device_handle *device = libusb_open_device_with_vid_pid(context, 0x06cb, 0x00f3);
    if (!device) {
        fputs("Cannot open Synaptics 06cb:00f3. Check USB presence and device permissions.\n", stderr);
        libusb_exit(context);
        return 1;
    }
    rc = libusb_claim_interface(device, 0);
    if (rc == 0) {
        rc = query_version(device);
        int release_rc = libusb_release_interface(device, 0);
        if (rc == 0)
            rc = release_rc;
    }
    if (rc < 0)
        fprintf(stderr, "%s\n", libusb_error_name(rc));
    libusb_close(device);
    libusb_exit(context);
    return rc < 0;
}

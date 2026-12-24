// GPL-2.0 — choose only documented FL2000 endpoint layouts.
// Prefer the upstream interface 0 / alt 1 when present, then interface 1 / alt 0.
#ifndef FL_USB_LAYOUT_H
#define FL_USB_LAYOUT_H
typedef struct { int iface, alt, score; } FLUSBLayout;
static inline void fl_usb_consider(FLUSBLayout *p, int iface, int alt,
                                  unsigned ep, unsigned type, int prefer_stream) {
    if (ep != 0x01 || (type & 3) != 2) return; // bulk OUT only
    int score = 0;
    if (iface == 0 && alt == 1) score = prefer_stream ? 1 : 3;
    if (iface == 1 && alt == 0) score = prefer_stream ? 3 : 1;
    if (score > p->score) *p = (FLUSBLayout){iface, alt, score};
}
#endif

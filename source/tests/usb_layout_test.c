#include "../usb_layout.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    FLUSBLayout p = {-1,-1,0};
    fl_usb_consider(&p, 0, 1, 0x81, 2, 0); assert(!p.score);
    fl_usb_consider(&p, 0, 1, 1, 3, 0); assert(!p.score);
    fl_usb_consider(&p, 2, 0, 1, 2, 0); assert(!p.score);
    fl_usb_consider(&p, 1, 0, 1, 2, 0); assert(p.iface==1 && p.alt==0);
    fl_usb_consider(&p, 0, 1, 1, 2, 0); assert(p.iface==0 && p.alt==1);
    p = (FLUSBLayout){-1,-1,0};
    fl_usb_consider(&p, 0, 1, 1, 2, 1);
    fl_usb_consider(&p, 1, 0, 1, 2, 1); assert(p.iface==1 && p.alt==0);
    puts("USB layout tests passed"); return 0;
}

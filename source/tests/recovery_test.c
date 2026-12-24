#include "../recovery_policy.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    FLRecovery r = {0};
    assert(fl_recovery_ready(&r, 100));
    assert(fl_recovery_fail(&r, 100) == 2);
    assert(!fl_recovery_ready(&r, 101.999));
    assert(fl_recovery_ready(&r, 102));
    assert(fl_recovery_fail(&r, 102) == 4);
    assert(fl_recovery_fail(&r, 106) == 8);
    assert(fl_recovery_fail(&r, 114) == 16);
    assert(fl_recovery_fail(&r, 130) == 0 && r.paused);
    assert(!fl_recovery_ready(&r, 1000000));
    assert(fl_recovery_fail(&r, 140) == 0 && r.failures == FL_RECOVERY_LIMIT);
    fl_recovery_reset(&r);
    assert(!r.paused && r.failures == 0 && fl_recovery_ready(&r, 140));
    fl_recovery_fail(&r, 150);
    fl_recovery_begin(&r, 160);
    fl_recovery_progress(&r, 249, true);
    assert(r.failures == 1);
    fl_recovery_progress(&r, 250, false);
    fl_recovery_progress(&r, 251, true);
    fl_recovery_progress(&r, 340, true);
    assert(r.failures == 1);
    fl_recovery_progress(&r, 341, true);
    assert(r.failures == 0 && fl_recovery_ready(&r, 341));
    puts("PASS: retries, elapsed-time backoff, pause, manual reset, sustained progress, interrupted progress");
}

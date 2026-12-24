/* FL2000 Stability fork, GPL-2.0. Portable reconnect policy.
 * Time is monotonic seconds. One owner (the engine queue) mutates state. */
#ifndef FL_RECOVERY_POLICY_H
#define FL_RECOVERY_POLICY_H
#include <stdbool.h>
#define FL_RECOVERY_LIMIT 5
#define FL_RECOVERY_HEALTHY_SECONDS 90.0
typedef struct {
    unsigned failures;
    double next_attempt;
    double healthy_since;
    bool paused;
    bool tracking;
} FLRecovery;
static inline void fl_recovery_reset(FLRecovery *r) { *r = (FLRecovery){0}; }
static inline unsigned fl_recovery_fail(FLRecovery *r, double now) {
    static const unsigned delays[] = {2, 4, 8, 16};
    r->tracking = false;
    if (r->failures < FL_RECOVERY_LIMIT) r->failures++;
    if (r->failures >= FL_RECOVERY_LIMIT) { r->paused = true; return 0; }
    unsigned delay = delays[r->failures - 1];
    r->next_attempt = now + delay;
    return delay;
}
static inline bool fl_recovery_ready(const FLRecovery *r, double now) {
    return !r->paused && now >= r->next_attempt;
}
static inline void fl_recovery_begin(FLRecovery *r, double now) {
    r->healthy_since = now;
    r->tracking = true;
}
static inline void fl_recovery_progress(FLRecovery *r, double now, bool advancing) {
    if (!advancing) { r->tracking = false; return; }
    if (!r->tracking) { fl_recovery_begin(r, now); return; }
    if (now - r->healthy_since >= FL_RECOVERY_HEALTHY_SECONDS) fl_recovery_reset(r);
}
#endif

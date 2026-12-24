#!/bin/bash
# Temporarily unload the two known Fresco 1.5.2 launch services. No deletion,
# persistent disable, security settings or changes to DisplayLink/UDisplay.
set -euo pipefail
if [[ "$(uname -s)" != Darwin ]]; then echo "Run on your Mac." >&2; exit 1; fi
if [[ "$(id -u)" == 0 ]]; then echo "Use your normal macOS account, not sudo for this whole script." >&2; exit 1; fi
user_domain="gui/$(id -u)"
agent="com.frescologic.fl2000_display"
daemon="com.frescologic.fl2000_daemon"
agent_plist="/Library/LaunchAgents/$agent.plist"
daemon_plist="/Library/LaunchDaemons/$daemon.plist"
state_dir="$HOME/Library/Application Support/FL2000 Stability"
state="$state_dir/legacy-paused"
umask 077
case "${1:-status}" in
 status)
   echo "Original Fresco service status:"
   if launchctl print "$user_domain/$agent" >/dev/null 2>&1; then echo "$agent: loaded"; else echo "$agent: not loaded"; fi
   if sudo launchctl print "system/$daemon" >/dev/null 2>&1; then echo "$daemon: loaded"; else echo "$daemon: not loaded or inaccessible"; fi
   pgrep -lf 'fl2000_display|fl2000_daemon' || true
   ;;
 pause)
   [[ -f "$agent_plist" && -f "$daemon_plist" ]] || { echo "Expected original Fresco 1.5.2 services not found." >&2; exit 1; }
   echo "Disconnect your Fresco USB adapter before pausing. Other graphics drivers are untouched."
   sudo -v
   mkdir -p "$state_dir"
   touch "$state"
   if launchctl print "$user_domain/$agent" >/dev/null 2>&1; then
     grep -qxF agent "$state" || echo agent >> "$state"
     launchctl bootout "$user_domain/$agent"
   fi
   if sudo launchctl print "system/$daemon" >/dev/null 2>&1; then
     grep -qxF daemon "$state" || echo daemon >> "$state"
     sudo launchctl bootout "system/$daemon"
   fi
   sleep 1
   if pgrep -x fl2000_display >/dev/null || pgrep -x fl2000_daemon >/dev/null; then
     echo "A legacy process remains. Do not launch the new driver yet. Run status." >&2; exit 1
   fi
   echo "Legacy processes paused. Reboot or login may load them again; recheck before using the fork."
   ;;
 resume)
   [[ -f "$state" ]] || { echo "No recorded pause to restore."; exit 0; }
   if pgrep -x FL2000Display >/dev/null; then echo "Quit FL2000 Stability or other FL2000 Display apps before restoring." >&2; exit 1; fi
   sudo -v
   if grep -qxF daemon "$state" && ! sudo launchctl print "system/$daemon" >/dev/null 2>&1; then sudo launchctl bootstrap system "$daemon_plist"; fi
   if grep -qxF agent "$state" && ! launchctl print "$user_domain/$agent" >/dev/null 2>&1; then launchctl bootstrap "$user_domain" "$agent_plist"; fi
   rm "$state"
   echo "Restored the previously loaded services."
   ;;
 *) echo "Usage: $0 status|pause|resume" >&2; exit 2;;
esac

#!/bin/bash
# run_chk.sh <statusfile> <test> ... : one numbers test after the other; a test with arguments is written "name:arg"
cd "$(dirname "$0")"; st=plan/runs/$1.status; rm -f $st; shift
for t in "$@"; do n=${t%%:*}; a=""; [ "$t" != "$n" ] && a=${t#*:}; bash tests/runp.sh tests/$n.py $a >/dev/null 2>&1; cp plan/runs/$n.log plan/runs/$n$( [ -n "$a" ] && echo "_${a#--}" ).log.keep 2>/dev/null; echo "done $t" >> $st; done
echo ALLDONE >> $st

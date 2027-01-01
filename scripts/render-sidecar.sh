#!/usr/bin/env bash
#
# render-sidecar.sh — OOM self-attribution + hang-watchdog units for the
# "Render with Quarto (Docker)" step of .github/workflows/render-quarto.yml.
#
# WHY THIS FILE EXISTS (post-v1.3.44 — the GitHub 21000-char expression cap)
#   A `run:` block that embeds ${{ ... }} expressions is measured by the
#   Actions service as ONE expression against its 21000-char cap. The
#   v1.3.37 watchdog growth + the v1.3.38 OOM-attribution growth pushed the
#   render run-block to ~39.6K chars with three ${{ inputs.* }} tokens
#   inside, and every consumer run of tags v1.3.41…v1.3.44 died at workflow
#   preparation (0 jobs) with:
#     (Line 454, Col 14): Exceeded max expression length 21000
#   The fix is a size refactor, not a feature removal, in two parts:
#     1. every ${{ ... }} token was hoisted out of every run-block into the
#        owning step's env: mapping — the render run-block is now
#        expression-free, so the cap no longer applies to it at all;
#     2. this file carries the two large sentinel-delimited units so the
#        block keeps real margin even if a future edit re-introduces an
#        expression. The units are a PURE MOVE: byte-identical between the
#        sentinels, except the three input assignments at the top of the
#        watchdog unit, which now read the step env vars HANG_MINUTES /
#        HANG_ACTION / HANG_EXT_MAX (hoisted from inputs.hang-detection-
#        minutes / inputs.hang-action / inputs.hang-max-extensions).
#
# HOW IT IS LOADED
#   The render step sources it from the utils checkout:
#     . "$GITHUB_WORKSPACE/_quarto-utils/scripts/render-sidecar.sh"
#   The "Checkout utilities repo" step already pinned that checkout to
#   inputs.utils-ref, so the sourced units are exactly the caller's
#   requested ref — no second network fetch (the render already depends on
#   this checkout for the shared quarto config). The source is FAIL-CLOSED:
#   a missing file aborts the render step with a clear ::error:: + exit 1 —
#   never a silent skip, which would regress the watchdog liveness
#   corroboration, the OOM self-attribution and the hang forensics.
#
# ENVIRONMENT CONTRACT (provided by the render step before the source)
#   HANG_MINUTES     inputs.hang-detection-minutes (0 = watchdog off)
#   HANG_ACTION      inputs.hang-action ('kill' | 'report-only')
#   HANG_EXT_MAX     inputs.hang-max-extensions (liveness-extension bound)
#   RENDER_CONTAINER, RENDER_LOG, QUARTO_IMAGE — set by the step/script
#   GITHUB_WORKSPACE, GITHUB_STEP_SUMMARY      — runner defaults
#
# Sourced, not executed: the caller's shell options apply (the render step
# runs under the Actions default `bash -e`). This file defines
# capture_oom_attribution and the wd_* helpers, validates the hoisted
# inputs, and arms the watchdog subshell (WATCHDOG_PID) when HANG_MINUTES
# is non-zero.
#
# SENTINELS ARE LOAD-BEARING: scripts/test-hang-watchdog.sh extracts both
# units verbatim from THIS file. Do not reflow the sentinel comments.

# >>> OOM-CAPTURE-BEGIN — extracted verbatim by scripts/test-hang-watchdog.sh
#     (case i: every arm must be non-fatal); do not reflow the sentinels.
# v1.3.38: OOM self-attribution, emitted to the RETAINED JOB LOG (the
# quota-immune transport be6ee49 established). Called on the two death
# paths: the watchdog forensics block (container still alive -> the
# exec arm adds the container's own cgroup view) and the PIPESTATUS
# failure branch (normal death -> runs BEFORE the EXIT trap's rm arm,
# so docker inspect may still win the --rm auto-delete race).
# The decisive fields are the SIDECAR cgroup's memory.events pair:
#   memory.events        aggregates the whole subtree — a docker-
#                          enforced OOM of the render child lands here
#                          (max/oom/oom_kill) while the sidecar's own
#                          cap stayed untouched;
#   memory.events.local  fires only when the SIDECAR's own cgroup cap
#                          is hit.
# Non-zero local counters alongside OOMKilled=false = the old
# unattributable shape, now positively attributed to the cluster-side
# ceiling instead of the render. ARC runner pods are ephemeral (one
# job per pod), so the counters are per-run by construction.
# The helper container trick is required because the step's own shell
# lives in the RUNNER container's cgroup, a sibling of the sidecar's:
# a container started BY the sidecar's dockerd is a cgroup child of
# dockerd, hence its parent cgroup IS the sidecar container's cgroup.
# --cgroupns=host + a read-only /sys/fs/cgroup bind (resolved in the
# daemon's mount namespace) exposes it. The cgroup-v1 fallback reads
# the equivalent files. No --oom-score-adj: the cap is cgroup-wide, a
# per-process adj does not change which ceiling fires.
capture_oom_attribution() {
  echo "=== oom-attribution ${1:-death} $(date -Is 2>/dev/null || date) ==="
  docker inspect -f 'OOMKilled={{.State.OOMKilled}} ExitCode={{.State.ExitCode}} OOMKilledAt={{.State.FinishedAt}}' "$RENDER_CONTAINER" 2>/dev/null \
    || echo "oom-attribution: docker inspect failed (container auto-deleted by --rm, or daemon unreachable)"
  docker exec "$RENDER_CONTAINER" sh -c 'for f in memory.max memory.current memory.events memory.events.local memory.peak; do echo "--- self-cgroup $f ---"; cat "/sys/fs/cgroup/$f" 2>/dev/null || echo "(absent)"; done' 2>/dev/null \
    || echo "oom-attribution: self-cgroup not readable (container already gone)"
  # Single-line sh -c on purpose: shellcheck only parses the literal as an
  # inner script when sh -c is the direct command (a `timeout 90` prefix or a
  # multi-line literal both degrade it to plain-string analysis -> SC2016 on
  # every $var). No timeout wrapper: same un-guarded-daemon posture as the
  # inspect/exec arms and be6ee49's forensics; step/job timeouts backstop.
  docker run --rm --cgroupns=host -v /sys/fs/cgroup:/hostcg:ro "$QUARTO_IMAGE" sh -c 'p=$(sed -n "s|^0::|/|p" /proc/1/cgroup 2>/dev/null); if [ -n "$p" ]; then d=$(dirname "$p"); for f in memory.max memory.current memory.events memory.events.local memory.peak; do echo "--- sidecar-cgroup $d $f ---"; cat "/hostcg$d/$f" 2>/dev/null || echo "(absent)"; done; else m=$(sed -n "s|^[0-9]*:memory:|/|p" /proc/1/cgroup 2>/dev/null); if [ -n "$m" ]; then d=$(dirname "$m"); for f in memory.limit_in_bytes memory.usage_in_bytes memory.failcnt memory.oom_control; do echo "--- sidecar-cgroup-v1 $d $f ---"; cat "/hostcg/memory$d/$f" 2>/dev/null || echo "(absent)"; done; else echo "oom-attribution: no cgroup path in /proc/1/cgroup"; fi; fi' 2>/dev/null || echo "oom-attribution: sidecar-cgroup helper failed (cgroupns flag/daemon/mount unsupported)"
  return 0
}
# <<< OOM-CAPTURE-END

# --- v1.3.31-candidate: hang watchdog (input hang-detection-minutes, 0=off) ---
# Inactivity cap on the render stream: liveness = max mtime of RENDER_LOG and
# quarto-exec.log; on sustained silence the sidecar dumps forensics, emits a
# ::error::HANG-DETECTED annotation and docker-kills the render container so
# `docker run` exits non-zero. The PIPESTATUS branch below stays the SOLE
# step-status decider (subshell runs `set +e`, every probe `|| true`; the
# guarded if keeps the main `bash -e` shell inert when the feature is off).
#
# v1.3.37 — INACTIVITY IS A TRIGGER, NOT A VERDICT. The pre-v1.3.37 sidecar
# killed on the mtime deadline alone and only inspected kernel state AFTER the
# decision, so a legitimately-busy-but-silent cell (a live python3 kernel
# compiling/loading, no stream output) was indistinguishable from a wedged one.
# DEV-EXP run 39201344899 / job 117894776666 is exactly that shape: the trip
# was correct-by-rule at [17/32] with a kernel started 2.5 s earlier, and the
# evidence needed to attribute it was destroyed by the artifact-quota error.
# Before ANY kill the sidecar now corroborates liveness with two `docker top`
# samples WATCHDOG_PROBE_SECS apart, reading per-PID CPU from
# $PROC_ROOT/<pid>/stat (utime+stime clock ticks) and falling back to the ps
# TIME column when /proc is unreadable. Verdicts:
#   kernel child present AND accumulating CPU -> NO kill:
#     ::warning::LIVE-KERNEL-CORROBORATED (names the live PID, the CPU delta
#     and the elapsed silence) + a bounded re-arm. See hang-max-extensions:
#     the bound is what keeps a 20-min cap from becoming an unbounded hang.
#   no kernel child, OR zero CPU delta across both samples -> the v1.3.36
#     path VERBATIM: ::error::HANG-DETECTED -> forensics -> docker kill ->
#     exit 137. Message shape and exit code are an encoded contract.
#   process table vanished during the probe and the container is no longer
#     running -> ::notice::HANG-WATCHDOG-STOOD-DOWN, no kill, no false error.
# Every new outcome uses a NEW marker; HANG-DETECTED is never modified.
# hang-detection-minutes=0 still disables the whole block: the guard below
# is byte-identical, so the 35 wrappers that never set it are unaffected.
# >>> WATCHDOG-BEGIN — extracted verbatim by scripts/test-hang-watchdog.sh;
#     do not reflow the sentinels or change the block's variable surface.
# post-v1.3.44 (expression-cap fix): the three inputs.* expression tokens
# were hoisted to the render step's env: mapping — this unit now reads the
# step env vars instead of embedding GitHub expressions (a run-block
# containing them is measured as one expression against the 21000-char cap).
HANG_MIN="${HANG_MINUTES}"
HANG_MODE="${HANG_ACTION}"
# HANG_EXT_MAX is consumed directly from the step env (the hoisted input
# variable keeps its name); the case validation below reads/mutates it.
case "$HANG_MODE" in
  kill|report-only) ;;
  *)
    echo "::warning::HANG-WATCHDOG-CONFIG: unknown hang-action '$HANG_MODE' — falling back to 'kill' (the v1.3.36 contract)"
    HANG_MODE="kill"
    ;;
esac
case "$HANG_EXT_MAX" in
  ''|*[!0-9]*)
    echo "::warning::HANG-WATCHDOG-CONFIG: hang-max-extensions '$HANG_EXT_MAX' is not a non-negative integer — using 3"
    HANG_EXT_MAX=3
    ;;
esac
# Tunables. `: "${V:=d}"` (not a plain assignment) is deliberate: it is the
# seam scripts/test-hang-watchdog.sh uses to fast-forward the sidecar, and it
# costs nothing on the runner. Values in seconds.
: "${WATCHDOG_POLL_SECS:=30}"
: "${WATCHDOG_PROBE_SECS:=60}"
: "${WATCHDOG_EXTEND_SECS:=300}"
: "${PROC_ROOT:=/proc}"
WATCHDOG_PID=""
if [ -n "$HANG_MIN" ] && [ "$HANG_MIN" != "0" ]; then
  echo ">> Hang watchdog armed: ${HANG_MIN}-min inactivity cap (container: $RENDER_CONTAINER)"
  echo ">> Liveness corroboration ON: probe ${WATCHDOG_PROBE_SECS}s x2, extend ${WATCHDOG_EXTEND_SECS}s, max ${HANG_EXT_MAX} extensions (worst-case cap $(( HANG_MIN + (HANG_EXT_MAX * WATCHDOG_EXTEND_SECS / 60) )) min), action=${HANG_MODE}"
  (
    set +e
    LIMIT=$(( HANG_MIN * 60 ))
    FORENSICS_DIR="$GITHUB_WORKSPACE/hang-forensics"
    mkdir -p "$FORENSICS_DIR"
    DEADLINE=$(( $(date +%s) + LIMIT ))
    EXTEND_UNTIL=0
    EXT=0
    # wd_procs -> "<hostpid>\t<cpu>\t<cmd>" per container process, cpu in
    # hundredths of a second from the ps TIME column (the floor reading;
    # wd_cpu_ticks overrides it with finer /proc ticks when available).
    # Plain `docker top` (no -o/--format) is used on purpose: `-o` is not a
    # docker-top option and would be forwarded to ps inconsistently. The
    # default ps -ef layout is UID PID PPID C STIME TTY TIME CMD, so $2 is
    # the HOST pid and $7 the cumulative CPU time.
    wd_procs() {
      docker top "$RENDER_CONTAINER" 2>/dev/null | awk '
        NR == 1 { next }
        NF >= 8 {
          pid = $2; tm = $7; cmd = $8
          for (i = 9; i <= NF; i++) cmd = cmd " " $i
          n = split(tm, a, ":"); sec = 0
          for (j = 1; j <= n; j++) sec = sec * 60 + (a[j] + 0)
          printf "%s\t%d\t%s\n", pid, sec * 100, cmd
        }'
    }
    # wd_cpu_ticks <pid> -> utime+stime clock ticks from /proc, or exit != 0.
    # Fields 1-2 (pid, comm) are stripped with ${s##*) } because comm may
    # contain spaces; utime/stime are then the 12th/13th remaining tokens.
    # A mismatched CONFIG_HZ only rescales the delta — the corroborator tests
    # the SIGN of the delta, never its magnitude, so it stays correct.
    wd_cpu_ticks() {
      local raw
      [ -r "$PROC_ROOT/$1/stat" ] || return 1
      raw=$(cat "$PROC_ROOT/$1/stat" 2>/dev/null) || return 1
      raw="${raw##*) }"
      awk -v s="$raw" 'BEGIN {
        n = split(s, f, /[ \t]+/)
        if (n < 13) exit 1
        t = f[12] + f[13]
        if (t !~ /^[0-9]+$/) exit 1
        print t
      }'
    }
    # wd_snapshot -> "<total_cpu>|<kernel_pid>|<kernel_cpu>", empty (status 1)
    # when the container exposes no process table at all (already gone, or
    # `docker top` unusable). That is deliberately NOT read as "dead": the
    # caller re-checks with wd_running before suppressing the report, and the
    # pre-v1.3.37 kill semantics stay reachable — fail-toward-today, never
    # fail-open into an unbounded run.
    wd_snapshot() {
      local procs pid cpu cmd total kpid kcpu ticks
      procs=$(wd_procs)
      [ -n "$procs" ] || return 1
      total=0; kpid=""; kcpu=0
      while IFS=$'\t' read -r pid cpu cmd; do
        [ -n "$pid" ] || continue
        ticks=$(wd_cpu_ticks "$pid") && cpu="$ticks"
        total=$(( total + cpu ))
        # Kernel-child patterns for the engines this fleet renders with
        # (python3/ipykernel, R/IRkernel, julia/IJulia, java jshell,
        # JS/deno kernel). DEV-EXP hung on a python3 kernel.
        case "$cmd" in
          *ipykernel*|*jupyter*|*IRkernel*|*IJulia*|*xeus*|*jshell*|*kernel.js*)
            kpid="$pid"; kcpu=$(( kcpu + cpu )) ;;
        esac
      done <<< "$procs"
      echo "$total|$kpid|$kcpu"
    }
    wd_running() {
      [ "$(docker inspect --format '{{.State.Running}}' "$RENDER_CONTAINER" 2>/dev/null)" = "true" ]
    }
    while true; do
      sleep "$WATCHDOG_POLL_SECS"
      NOW=$(date +%s)
      LOG_MTIME=0
      for f in "$RENDER_LOG" "$GITHUB_WORKSPACE/quarto-exec.log"; do
        [ -e "$f" ] || continue
        M=$(stat -c %Y "$f" 2>/dev/null || stat -f %m "$f" 2>/dev/null || echo 0)
        [ "$M" -gt "$LOG_MTIME" ] && LOG_MTIME=$M
      done
      if [ "$LOG_MTIME" -eq 0 ]; then
        DEADLINE=$(( NOW + LIMIT ))  # no log yet: keep resetting (pull/startup grace)
        continue
      fi
      DEADLINE=$(( LOG_MTIME + LIMIT ))
      [ "$NOW" -le "$DEADLINE" ] && continue
      # Granted liveness extension still in force: stay quiet.
      [ "$NOW" -le "$EXTEND_UNTIL" ] && continue
      SILENT_MIN=$(( (NOW - LOG_MTIME) / 60 ))
      PAGE=$(sed 's/\x1b\[[0-9;]*m//g' "$RENDER_LOG" 2>/dev/null | grep -oE '\[[0-9]+/[0-9]+\]' | tail -1)
      [ -n "$PAGE" ] || PAGE="unknown"
      # ---- v1.3.37: corroborate BEFORE deciding --------------------------
      LIVE=0; LIVE_PID=""; LIVE_DELTA=0; HAVE_TABLE=1
      S1=$(wd_snapshot)
      S2=""
      if [ -n "$S1" ]; then
        sleep "$WATCHDOG_PROBE_SECS"
        S2=$(wd_snapshot)
      fi
      if [ -z "$S1" ] || [ -z "$S2" ]; then
        HAVE_TABLE=0
      else
        # Snapshot fields: 1=container-wide CPU, 2=kernel host PID,
        # 3=kernel-child CPU (all in hundredths-of-a-second units when
        # /proc is unreadable, native clock ticks when it is readable).
        IFS='|' read -r -a SN1 <<< "$S1"
        IFS='|' read -r -a SN2 <<< "$S2"
        D_ALL=$(( ${SN2[0]:-0} - ${SN1[0]:-0} ))
        D_KERN=$(( ${SN2[2]:-0} - ${SN1[2]:-0} ))
        K2="${SN2[1]:-}"
        # Kernel child present AND CPU accumulating (kernel-scoped delta,
        # or container-wide progress if the kernel itself is idle while
        # pandoc/typesetting burns CPU). Conservative toward NOT killing.
        if [ -n "$K2" ] && { [ "$D_KERN" -gt 0 ] || [ "$D_ALL" -gt 0 ]; }; then
          LIVE=1
          LIVE_PID="$K2"
          if [ "$D_KERN" -gt 0 ]; then LIVE_DELTA="$D_KERN"; else LIVE_DELTA="$D_ALL"; fi
        fi
      fi
      if [ "$LIVE" -eq 1 ] && [ "$EXT" -lt "$HANG_EXT_MAX" ]; then
        EXT=$(( EXT + 1 ))
        EXTEND_UNTIL=$(( $(date +%s) + WATCHDOG_EXTEND_SECS ))
        echo "::warning::LIVE-KERNEL-CORROBORATED pid=$LIVE_PID cpu-delta=$LIVE_DELTA silence=${SILENT_MIN}min page=${PAGE} — not killing; extension ${EXT}/${HANG_EXT_MAX} granted (+${WATCHDOG_EXTEND_SECS}s)"
        continue
      fi
      if [ "$LIVE" -eq 1 ]; then
        echo "::warning::LIVE-KERNEL-EXTENSIONS-EXHAUSTED after ${EXT} extension(s) (bound hang-max-extensions=${HANG_EXT_MAX}); proceeding to the documented kill path at page ${PAGE}"
      fi
      if [ "$HAVE_TABLE" -eq 0 ] && ! wd_running; then
        # The render finished (or died) on its own during the probe window.
        # Killing a gone container is a no-op, but raising HANG-DETECTED for a
        # render that actually completed would be a false error — stay quiet.
        echo "::notice::HANG-WATCHDOG-STOOD-DOWN: no process table and container not running after ${SILENT_MIN} min inactivity at page ${PAGE} — no kill issued"
        break
      fi
      echo "::error::HANG-DETECTED after ${SILENT_MIN} min inactivity at page ${PAGE}"
      {  # forensics BEFORE kill
        echo "=== hang-forensics $(date -Is): ${SILENT_MIN} min silent, page ${PAGE} ==="
        echo "=== v1.3.37 corroboration: live=$LIVE kernel-pid='${LIVE_PID:-none}' cpu-delta=${LIVE_DELTA:-n/a} container-table=$HAVE_TABLE action=$HANG_MODE extensions=$EXT/$HANG_EXT_MAX ==="
        echo '--- ps -ef (quarto|docker|jupyter) ---'
        ps -ef | grep -E 'quarto|docker|jupyter' | grep -v grep || true
        echo '--- docker ps -a (label=ebpro-render=true) ---'
        docker ps -a --filter label=ebpro-render=true || true
        echo "--- docker inspect $RENDER_CONTAINER ---"
        docker inspect --format '{{.State.Status}} started={{.State.StartedAt}} OOMKilled={{.State.OOMKilled}} ExitCode={{.State.ExitCode}}' "$RENDER_CONTAINER" || true
        # v1.3.38: memory attribution. Container is still alive here, so the
        # exec arm adds its OWN cgroup view (memory.max proves the bound is
        # in effect, memory.current the pressure at hang time); the helper arm
        # snapshots the sidecar counters alongside. Non-fatal by construction.
        capture_oom_attribution "hang-forensics page=${PAGE}" || true
        echo '--- in-container process list (ps, /proc cmdline fallback) ---'
        docker exec "$RENDER_CONTAINER" ps -ef 2>/dev/null || docker exec "$RENDER_CONTAINER" sh -c 'for d in /proc/[0-9]*; do printf "%s " "${d#/proc/}"; tr "\0" " " < "$d/cmdline" 2>/dev/null; echo; done' 2>/dev/null || true
        # v1.3.32: replaced the old 'kernel log tails' probe (/tmp/*kernel*.log,
        # ~/.local/share/jupyter/log/*), structurally ALWAYS empty: quarto spawns
        # kernels via /tmp connection files without --log-file, so no kernel log
        # file ever exists in the render container (proven on 3 live captures).
        # Observed hang signature is an idle chrome-headless-shell, so capture the
        # headless-chromium profile dirs and singleton locks instead. 'docker logs'
        # was evaluated and deliberately SKIPPED as a pure content duplicate of the
        # tee'd RENDER_LOG (container stdio is double-sunk: client pipe + daemon
        # json-file; local test 2026-10-17: same lines both sides, interleaving
        # order only); the 'tail -n 40 $RENDER_LOG' below already covers it.
        echo '--- chrome profile dirs + singleton locks (in-container) ---'
        docker exec "$RENDER_CONTAINER" bash -lc 'ls -lad /tmp/.org.chromium.* /tmp/*hrome* 2>/dev/null; find /tmp -maxdepth 2 -name "SingletonLock" -exec ls -la {} \; 2>/dev/null' || true
        echo "--- tail -n 40 $RENDER_LOG ---"
        tail -n 40 "$RENDER_LOG" || true
        echo '--- ls -la _freeze .quarto ---'
        ls -la "$GITHUB_WORKSPACE/_freeze" "$GITHUB_WORKSPACE/.quarto" || true
      } > "$FORENSICS_DIR/hang-report.txt" 2>&1
      # v1.3.37 (survivability, part 1): echo the report to the sidecar's
      # stdout so it lands in the RETAINED JOB LOG. Before this change the
      # whole forensics block was redirected into a file and only ever
      # APPENDED to $GITHUB_STEP_SUMMARY, so it appeared in neither the job
      # log nor the artifact until upload — and summary_url is null for these
      # jobs, so a quota-blocked upload made the report unrecoverable.
      # Nothing is enlarged: same bytes, one extra transport.
      cat "$FORENSICS_DIR/hang-report.txt" 2>/dev/null || true
      cat "$FORENSICS_DIR/hang-report.txt" >> "$GITHUB_STEP_SUMMARY" 2>/dev/null || true
      if [ "$HANG_MODE" = "report-only" ]; then
        echo "::warning::HANG-REPORT-ONLY page=${PAGE} silence=${SILENT_MIN}min: hang-action=report-only — docker kill SUPPRESSED, render left running; render-timeout-minutes is the remaining backstop"
      else
        docker kill "$RENDER_CONTAINER" >/dev/null 2>&1 || true
      fi
      echo "$PAGE" > "$GITHUB_WORKSPACE/.hang-detected" 2>/dev/null || true
      break
    done
  ) &
  WATCHDOG_PID=$!
fi
# <<< WATCHDOG-END

# --- TCH-22: capture instrumentation (evidence path, NOT a fix) ----------------
# Input: EBPRO_INSTRUMENTATION — the workflow_call input `instrumentation`,
# hoisted to the render step env EXACTLY like HANG_* (the run-block stays
# expression-free). This file is sourced by the render step, so the parse
# below sees the step env, and DOCKER_ARGS (built earlier in the run-block)
# is in scope: the -e args appended here reach the `docker run` invocation.
#   OFF (empty)  = HARD ZERO-BEHAVIOUR-CHANGE: no captures dir, no DOCKER_ARGS
#                  mutation, no poller, no log line (baseline unchanged).
#   ON           = `all` or a comma subset of {chrome-stderr, chrome-internal,
#                  procmon, netmon}: banner CAPTURE-ON, hang-forensics/captures/
#                  + pre.bash written to the workspace, six -e env vars
#                  appended to DOCKER_ARGS, and a BOUNDED background poller
#                  watching hang-forensics/captures/pre.bash-ran.
# The workspace is bind-mounted at /workdir (workflow: -v "$GITHUB_WORKSPACE":
# /workdir), so the host-written pre.bash reaches the container at
# /workdir/hang-forensics/captures/pre.bash through BASH_ENV — the primary
# precmd seam (P2-3: the guarded explicit-source shape
# `[ -n "$EBPRO_CAPTURE_PRECMD" ] && source "$EBPRO_CAPTURE_PRECMD"` applies
# ONLY where an explicit-source seam exists; the workflow `bash -lc ... quarto
# render` line carries none and is deliberately NOT touched — next-run-only
# per P1-2).
# strace arm: the host docker argv must NOT change (no --cap-add SYS_PTRACE),
# so procmon degrades to container-side /proc polling and netmon to the
# chrome-side --log-net-log attempt (open S4, support UNVERIFIED).
# Every outcome uses a NEW marker: CAPTURE-ON / CAPTURE-ENGAGED / CAPTURE-NOOP
# / CAPTURE-CONFIG / CAPTURE-PRE / CAPTURE-CHROME / CAPTURE-NETMON. No existing
# marker (HANG-DETECTED, LIVE-KERNEL-*, ...) is modified.
# >>> CAPTURE-BEGIN — extracted verbatim by the TCH-22 validation harness;
#     do not reflow the sentinels.
CAPTURE_CHROME_STDERR="${CAPTURE_CHROME_STDERR:-0}"
CAPTURE_CHROME_INTERNAL="${CAPTURE_CHROME_INTERNAL:-0}"
CAPTURE_PROCMON="${CAPTURE_PROCMON:-0}"
CAPTURE_NETMON="${CAPTURE_NETMON:-0}"
CAPTURE_UMBRELLA="${EBPRO_INSTRUMENTATION:-}"
if [ -n "$CAPTURE_UMBRELLA" ]; then
  case "$CAPTURE_UMBRELLA" in
    all)
      CAPTURE_CHROME_STDERR=1
      CAPTURE_CHROME_INTERNAL=1
      CAPTURE_PROCMON=1
      CAPTURE_NETMON=1
      ;;
    *)
      IFS=',' read -r -a CAPTURE_TOKENS <<< "$CAPTURE_UMBRELLA"
      for CAPTURE_TOK in "${CAPTURE_TOKENS[@]}"; do
        CAPTURE_TOK="${CAPTURE_TOK#"${CAPTURE_TOK%%[![:space:]]*}"}"
        CAPTURE_TOK="${CAPTURE_TOK%"${CAPTURE_TOK##*[![:space:]]}"}"
        case "$CAPTURE_TOK" in
          '')
            ;;
          chrome-stderr)
            CAPTURE_CHROME_STDERR=1
            ;;
          chrome-internal)
            CAPTURE_CHROME_INTERNAL=1
            ;;
          procmon)
            CAPTURE_PROCMON=1
            ;;
          netmon)
            CAPTURE_NETMON=1
            ;;
          all)
            CAPTURE_CHROME_STDERR=1
            CAPTURE_CHROME_INTERNAL=1
            CAPTURE_PROCMON=1
            CAPTURE_NETMON=1
            ;;
          *)
            echo "::warning::CAPTURE-CONFIG: unknown instrumentation token '$CAPTURE_TOK' in EBPRO_INSTRUMENTATION='$CAPTURE_UMBRELLA' — ignored; valid tokens: all, chrome-stderr, chrome-internal, procmon, netmon"
            ;;
        esac
      done
      ;;
  esac
fi
CAPTURE_KNOBS=""
if [ "$CAPTURE_CHROME_STDERR" = "1" ]; then CAPTURE_KNOBS="${CAPTURE_KNOBS:+$CAPTURE_KNOBS,}chrome-stderr"; fi
if [ "$CAPTURE_CHROME_INTERNAL" = "1" ]; then CAPTURE_KNOBS="${CAPTURE_KNOBS:+$CAPTURE_KNOBS,}chrome-internal"; fi
if [ "$CAPTURE_PROCMON" = "1" ]; then CAPTURE_KNOBS="${CAPTURE_KNOBS:+$CAPTURE_KNOBS,}procmon"; fi
if [ "$CAPTURE_NETMON" = "1" ]; then CAPTURE_KNOBS="${CAPTURE_KNOBS:+$CAPTURE_KNOBS,}netmon"; fi
if [ -n "$CAPTURE_KNOBS" ]; then
  echo "CAPTURE-ON knobs=$CAPTURE_KNOBS"
  CAPTURE_DIR="$GITHUB_WORKSPACE/hang-forensics/captures"
  if ! mkdir -p "$CAPTURE_DIR" 2>/dev/null; then
    echo "::warning::CAPTURE-CONFIG: could not create $CAPTURE_DIR — capture instrumentation disabled for this run (the render is unaffected)"
  else
    if cat > "$CAPTURE_DIR/pre.bash" <<'EBPRO_CAPTURE_PRE_EOF'
#!/bin/sh
# eBpro TCH-22 capture precmd — written by the render-sidecar.sh capture unit
# to hang-forensics/captures/pre.bash in the workspace and delivered to the
# render container as /workdir/hang-forensics/captures/pre.bash via
# `-e BASH_ENV=...` on `docker run`. Sourced by the container's `bash -lc` —
# and by EVERY later non-interactive bash in the container (bash cell engines
# included), so each action below is idempotent and silent on success.
# BEST-EFFORT CONTRACT: nothing here may abort the render — every step is
# guarded, and a failure emits a ::warning::CAPTURE-PRE line then moves on.
# The marker is written FIRST: it proves the BASH_ENV seam fired even if
# everything after it fails (the host poller watches for it).
CAPTURE_DIR="${EBPRO_CAPTURE_DIR:-/workdir/hang-forensics/captures}"
mkdir -p "$CAPTURE_DIR" 2>/dev/null || true
: > "$CAPTURE_DIR/pre.bash-ran" 2>/dev/null || true
cap_warn() { echo "::warning::CAPTURE-PRE: $*" >&2; }
CAPTURE_CHROME_STDERR="${CAPTURE_CHROME_STDERR:-0}"
CAPTURE_CHROME_INTERNAL="${CAPTURE_CHROME_INTERNAL:-0}"
CAPTURE_PROCMON="${CAPTURE_PROCMON:-0}"
CAPTURE_NETMON="${CAPTURE_NETMON:-0}"

# --- (1) chrome-headless-shell launcher swap (fail-closed: exactly 1 match) --
CAP_N=0
CAP_LAUNCHER=""
for cap_f in /home/jovyan/.local/share/quarto/chrome-headless-shell/linux-*/chrome-headless-shell; do
  [ -f "$cap_f" ] || continue
  CAP_N=$(( CAP_N + 1 ))
  CAP_LAUNCHER="$cap_f"
done
if [ "$CAP_N" -ne 1 ]; then
  cap_warn "chrome launcher glob matched $CAP_N path(s) under /home/jovyan/.local/share/quarto/chrome-headless-shell/linux-*/chrome-headless-shell — expected exactly 1; launcher swap SKIPPED (fail-closed, no partial state)"
elif [ -f "${CAP_LAUNCHER}.orig-eBpro" ]; then
  : # already swapped by an earlier BASH_ENV source in this container (idempotent)
elif ! cp -p "$CAP_LAUNCHER" "${CAP_LAUNCHER}.orig-eBpro" 2>/dev/null; then
  cap_warn "could not back up launcher $CAP_LAUNCHER to .orig-eBpro — swap SKIPPED (no partial state)"
else
  if cat > "${CAP_LAUNCHER}.tmp-eBpro" <<'EBPRO_CHROME_WRAPPER_EOF'
#!/bin/sh
# eBpro TCH-22 chrome-headless-shell capture wrapper — written by pre.bash.
# Chains to the backed-up original launcher (chrome-headless-shell.orig-eBpro)
# and adds capture behaviour strictly gated on the CAPTURE_* env vars. POSIX
# sh; depends on nothing outside the container image + the /workdir bind mount.
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ORIG="$DIR/chrome-headless-shell.orig-eBpro"
REAL=""
if [ -x "$DIR/chrome-headless-shell.real" ]; then
  REAL="$DIR/chrome-headless-shell.real"
else
  for cand in "$DIR"/*.real; do
    if [ -x "$cand" ]; then REAL="$cand"; break; fi
  done
fi
CAPDIR="${EBPRO_CAPTURE_DIR:-/workdir/hang-forensics/captures}"
CSTDERR="${CAPTURE_CHROME_STDERR:-0}"
CINTERNAL="${CAPTURE_CHROME_INTERNAL:-0}"
CNETMON="${CAPTURE_NETMON:-0}"
cwarn() { echo "::warning::CAPTURE-CHROME: $*" >&2; }
[ -d "$CAPDIR" ] || mkdir -p "$CAPDIR" 2>/dev/null || true
if [ ! -x "$ORIG" ]; then
  cwarn "backup launcher $ORIG missing — cannot chain to the original binary"
  exit 127
fi
# CAPFLAGS is intentionally word-split at use sites: every flag is built from
# fixed tokens plus space-free paths (/workdir/hang-forensics/captures).
CAPFLAGS=""
BIN="$ORIG"
NETMON_ON=0
if [ "$CINTERNAL" = "1" ]; then
  # chrome-side internal logging: verbose chromium log to a capture file.
  export CHROME_LOG_FILE="$CAPDIR/chrome-internal.log"
  CAPFLAGS="$CAPFLAGS --enable-logging --v=1"
fi
if [ "$CNETMON" = "1" ]; then
  if [ -f "$CAPDIR/netlog.unsupported" ]; then
    # observable flag-drop recorded by a previous launch: fall back to the
    # sibling .real binary WITHOUT the capture flags (never proactive).
    if [ -n "$REAL" ]; then
      BIN="$REAL"
      echo "::warning::CAPTURE-NETMON-FALLBACK: exec-ing $REAL WITHOUT capture flags (observed --log-net-log flag-drop recorded at $CAPDIR/netlog.unsupported)" >&2
    else
      BIN="$ORIG"
      echo "::warning::CAPTURE-NETMON-FALLBACK: flag-drop recorded but no .real sibling found — exec-ing the original launcher WITHOUT --log-net-log" >&2
    fi
  else
    CAPFLAGS="$CAPFLAGS --log-net-log=$CAPDIR/netlog.json"
    NETMON_ON=1
  fi
fi
observe_netlog() {
  # bounded 10 s observer: records ONLY an OBSERVABLE flag-drop (netlog.json
  # absent after launch). Never blocks or kills the render.
  (
    sleep 10
    [ -f "$CAPDIR/netlog.json" ] && exit 0
    [ -f "$CAPDIR/netlog.unsupported" ] && exit 0
    : > "$CAPDIR/netlog.unsupported" 2>/dev/null || true
    if [ -n "$REAL" ]; then
      echo "::warning::CAPTURE-NETMON: --log-net-log did not produce $CAPDIR/netlog.json within 10 s of launch — headless-shell appears to DROP the flag (open S4); subsequent launches exec $REAL WITHOUT capture flags (the current launch is left untouched)" >&2
    else
      echo "::warning::CAPTURE-NETMON: --log-net-log did not produce $CAPDIR/netlog.json within 10 s of launch — headless-shell appears to DROP the flag (open S4); no .real sibling found, so no fallback binary is available" >&2
    fi
  ) &
}
if [ "$CSTDERR" = "1" ]; then
  # stderr tee: preserve pass-through to the original stderr and append a copy
  # to chrome-stderr.log. FIFO keeps it POSIX sh (no bash process substitution).
  LOGF="$CAPDIR/chrome-stderr.log"
  FIFO="$CAPDIR/.chrome-stderr.$$.fifo"
  if mkfifo "$FIFO" 2>/dev/null; then
    tee -a "$LOGF" >&2 < "$FIFO" &
    TEEPID=$!
    "$BIN" $CAPFLAGS "$@" 2> "$FIFO" &
    CHILD=$!
    if [ "$NETMON_ON" = "1" ]; then observe_netlog; fi
    trap 'kill -TERM "$CHILD" 2>/dev/null' TERM INT
    RC=0
    while :; do
      wait "$CHILD"
      RC=$?
      kill -0 "$CHILD" 2>/dev/null || break
    done
    wait "$TEEPID" 2>/dev/null
    rm -f "$FIFO"
    exit "$RC"
  fi
  cwarn "mkfifo failed — stderr tee disabled, plain launcher exec"
fi
if [ "$NETMON_ON" = "1" ]; then
  observe_netlog
  "$BIN" $CAPFLAGS "$@" &
  CHILD=$!
  trap 'kill -TERM "$CHILD" 2>/dev/null' TERM INT
  RC=0
  while :; do
    wait "$CHILD"
    RC=$?
    kill -0 "$CHILD" 2>/dev/null || break
  done
  exit "$RC"
fi
exec "$BIN" $CAPFLAGS "$@"
EBPRO_CHROME_WRAPPER_EOF
  then
    if chmod 755 "${CAP_LAUNCHER}.tmp-eBpro" 2>/dev/null && mv -f "${CAP_LAUNCHER}.tmp-eBpro" "$CAP_LAUNCHER" 2>/dev/null; then
      : # swap complete (wrapper in place, original preserved as .orig-eBpro)
    else
      cap_warn "could not install the capture wrapper over $CAP_LAUNCHER — swap SKIPPED (original launcher intact, backup left at .orig-eBpro)"
      rm -f "${CAP_LAUNCHER}.tmp-eBpro" 2>/dev/null || true
    fi
  else
    cap_warn "could not write the wrapper temp file next to $CAP_LAUNCHER — swap SKIPPED (no partial state)"
  fi
fi

# --- (2) procmon: container-side /proc polling (no SYS_PTRACE needed) --------
if [ "$CAPTURE_PROCMON" = "1" ]; then
  if mkdir "$CAPTURE_DIR/.procmon.lock" 2>/dev/null; then
    (
      CAP_I=0
      while [ "$CAP_I" -lt 360 ]; do
        {
          echo "=== procmon $(date -Is 2>/dev/null || date) ==="
          for cap_d in /proc/[0-9]*; do
            cap_pid="${cap_d#/proc/}"
            cap_cmd=$(tr '\0' ' ' < "$cap_d/cmdline" 2>/dev/null)
            [ -n "$cap_cmd" ] || continue
            echo "$cap_pid $cap_cmd"
          done
        } >> "$CAPTURE_DIR/procmon.log" 2>/dev/null
        sleep 15
        CAP_I=$(( CAP_I + 1 ))
      done
    ) >/dev/null 2>&1 &
  else
    : # sampler already armed by an earlier BASH_ENV source (idempotent)
  fi
fi
EBPRO_CAPTURE_PRE_EOF
    then
      DOCKER_ARGS+=(-e BASH_ENV=/workdir/hang-forensics/captures/pre.bash)
      DOCKER_ARGS+=(-e EBPRO_CAPTURE_DIR=/workdir/hang-forensics/captures)
      DOCKER_ARGS+=(-e CAPTURE_CHROME_STDERR="$CAPTURE_CHROME_STDERR")
      DOCKER_ARGS+=(-e CAPTURE_CHROME_INTERNAL="$CAPTURE_CHROME_INTERNAL")
      DOCKER_ARGS+=(-e CAPTURE_PROCMON="$CAPTURE_PROCMON")
      DOCKER_ARGS+=(-e CAPTURE_NETMON="$CAPTURE_NETMON")
      # Bounded host-side marker poller (P1-2 hard gate). Background subshell:
      # never blocks or kills the render. Two bounded phases: (1) wait up to
      # 120 s for the render container to exist (docker run starts right after
      # this unit, --name "$RENDER_CONTAINER"; the marker short-circuits it),
      # then (2) the marker poll proper — 5 s interval, 120 s HARD CAP. A
      # missing marker means the BASH_ENV seam silently did NOT engage:
      # CAPTURE-NOOP, loudly.
      CAPTURE_MARKER="$CAPTURE_DIR/pre.bash-ran"
      (
        set +e
        CAPTURE_POLL_STEP=5
        CAPTURE_POLL_MAX=24   # 24 x 5 s = 120 s hard cap on the marker poll
        CAPTURE_WAIT_MAX=24   # 24 x 5 s = 120 s bound waiting for the container
        CAPTURE_W=0
        while [ "$CAPTURE_W" -lt "$CAPTURE_WAIT_MAX" ]; do
          [ -f "$CAPTURE_MARKER" ] && break
          docker inspect --format '{{.State.Running}}' "$RENDER_CONTAINER" >/dev/null 2>&1 && break
          sleep "$CAPTURE_POLL_STEP"
          CAPTURE_W=$(( CAPTURE_W + 1 ))
        done
        CAPTURE_P=0
        CAPTURE_SEEN=0
        while [ "$CAPTURE_P" -lt "$CAPTURE_POLL_MAX" ]; do
          if [ -f "$CAPTURE_MARKER" ]; then
            CAPTURE_SEEN=1
            break
          fi
          sleep "$CAPTURE_POLL_STEP"
          CAPTURE_P=$(( CAPTURE_P + 1 ))
        done
        if [ "$CAPTURE_SEEN" = "1" ]; then
          echo "CAPTURE-ENGAGED marker=$CAPTURE_MARKER (knobs=$CAPTURE_KNOBS)"
        else
          echo "::warning::CAPTURE-NOOP: marker $CAPTURE_MARKER never appeared within 120 s of the render container starting — the BASH_ENV pre.bash seam did NOT fire; capture instrumentation was a silent no-op this run (knobs=$CAPTURE_KNOBS)"
        fi
      ) &
    else
      echo "::warning::CAPTURE-CONFIG: could not write $CAPTURE_DIR/pre.bash — capture instrumentation disabled for this run (the render is unaffected)"
    fi
  fi
fi
# <<< CAPTURE-END

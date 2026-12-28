#!/usr/bin/env sh

# Synopsis:
# Test bin/run-program.sh by running the program in program-tests/maze with a
# stand-in for the caller on the other end of the two named pipes.

# Output:
# One line per test, and the differences for each test that fails.

# Example:
# ./bin/run-program-tests.sh

program_dir=$(realpath program-tests/maze)
exit_code=0

# Runs the program, answers each call with the next argument (or "ok" once
# they run out), and compares the calls, the output and the exit code.
check() {
    name="$1"
    expected_calls=$(printf '%b' "$2")
    expected_output="$3"
    expected_exit_code="$4"
    shift 4
    work_dir=$(mktemp -d)
    mkfifo "${work_dir}/calls" "${work_dir}/replies"

    INTEROP_CALLS="${work_dir}/calls" INTEROP_REPLIES="${work_dir}/replies" \
        bin/run-program.sh "${program_dir}" > "${work_dir}/output" 2>&1 &
    pid=$!

    exec 3< "${work_dir}/calls" 4> "${work_dir}/replies"
    while IFS= read -r line <&3; do
        printf '%s\n' "${line}" >> "${work_dir}/received"
        case "${line}" in @*) continue ;; esac
        printf '%b\n' "${1:-ok}" >&4
        [ $# -gt 0 ] && shift
    done
    exec 3<&- 4>&-

    wait "${pid}"
    actual_exit_code=$?
    calls=$(cat "${work_dir}/received")
    output=$(cat "${work_dir}/output")

    if [ "${calls}" = "${expected_calls}" ] && [ "${output}" = "${expected_output}" ] && [ "${actual_exit_code}" = "${expected_exit_code}" ]; then
        echo "${name}: passed"
    else
        echo "${name}: failed"
        echo "calls: expected '${expected_calls}', got '${calls}'"
        echo "output: expected '${expected_output}', got '${output}'"
        echo "exit code: expected ${expected_exit_code}, got ${actual_exit_code}"
        exit_code=1
    fi
}

check "calls carry their lines and replies reach the program" \
    '@launched\ttests.results_per_test\ttests.task_ids\tprograms.stdout\tprograms.executed_lines\nprogram_started\t0\n@line_started\t4\nmove\t4\n@line_started\t5\ncan_move\t5\n@line_started\t6\nturn_left\t6\n@line_started\t10\n@line_started\t11' "finished" 3 \
    'ok' 'ok' 'ok\ttrue' 'ok'

check "a false reply takes the other branch" \
    '@launched\ttests.results_per_test\ttests.task_ids\tprograms.stdout\tprograms.executed_lines\nprogram_started\t0\n@line_started\t4\nmove\t4\n@line_started\t5\ncan_move\t5\n@line_started\t8\nturn_right\t8\n@line_started\t10\n@line_started\t11' "finished" 3 \
    'ok' 'ok' 'ok\tfalse' 'ok'

check "an error reply stops the program with exit code 1" \
    '@launched\ttests.results_per_test\ttests.task_ids\tprograms.stdout\tprograms.executed_lines\nprogram_started\t0\n@line_started\t4\nmove\t4' "" 1 \
    'ok' 'error\tYou walked into a wall'

check "a done reply stops the program with exit code 0" \
    '@launched\ttests.results_per_test\ttests.task_ids\tprograms.stdout\tprograms.executed_lines\nprogram_started\t0\n@line_started\t4\nmove\t4' "" 0 \
    'ok' 'done'

program_dir=$(realpath program-tests/lines)

check "each line is sent as it runs, with the values it sets" \
    '@launched\ttests.results_per_test\ttests.task_ids\tprograms.stdout\tprograms.executed_lines\nprogram_started\t0\n@line_started\t11\n@variable_changed\t11\tsteps\t0\n@line_started\t13\n@variable_changed\t13\ti\t0\n@line_started\t14\n@line_started\t6\n@variable_changed\t6\ty\t0\nmove\t6\n@line_started\t7\n@variable_changed\t14\ti\t1\n@variable_changed\t14\tsteps\t1\n@line_started\t14\n@line_started\t6\n@variable_changed\t6\ty\t1\nmove\t6\n@line_started\t7\n@variable_changed\t14\ti\t0$0\n@variable_changed\t14\tsteps\t2\n@line_started\t16\n@variable_changed\t16\tname\t\0047a\\tb\0047\n@line_started\t17\n@variable_changed\t17\ttotal\t5\n@line_started\t18' "" 0

exit ${exit_code}

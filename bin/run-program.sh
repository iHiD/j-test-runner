#!/usr/bin/env bash

# Synopsis:
# Run a program once.
# The caller sets INTEROP_CALLS and INTEROP_REPLIES to the paths of two named
# pipes, and the program's library uses them.

# Arguments:
# $1: path to the folder that holds run.ijs

# Output:
# The program's stdout and stderr. Exits with the program's exit code.

# Example:
# ./bin/run-program.sh path/to/program/folder/

if [[ -z "$1" ]]; then
    echo "usage: ./bin/run-program.sh path/to/program/folder/"
    exit 1
fi

# The program inherits this open end of the calls pipe, so a caller that reads
# the pipe until it closes also reads the program's calls.
if [ -n "${INTEROP_CALLS:-}" ]; then
    exec 9> "${INTEROP_CALLS}"
    printf '@launched\ttests.results_per_test\ttests.task_ids\tprograms.stdout\tprograms.executed_lines\tprograms.structured_errors\tprograms.stdout_per_line\n' >&9
fi

cd "$1" || exit 1

# The world's interop layer loads these scripts before main.ijs.
# lines.ijs sends each line of main.ijs as it runs, with the values it sets.
# errors.ijs sends each error that stops the program, with its line, its type and the verbs it happened in.
# stdout.ijs sends what the program prints, with the line that printed it.
export INTEROP_SCRIPTS="/opt/test-runner/program/lines.ijs /opt/test-runner/program/errors.ijs /opt/test-runner/program/stdout.ijs"

# Read stdin from /dev/null so that jconsole exits when the script ends,
# instead of waiting for input.
exec /opt/j9.7/bin/jconsole run.ijs </dev/null

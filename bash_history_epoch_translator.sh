#!/bin/bash

# Initialize variables
START_DATE=""
END_DATE=""
START_EPOCH=0
END_EPOCH=9999999999 # Far future default

# Parse command line options
options=$(getopt -o "" -l stime:,etime: -- "$@")
if [ $? -ne 0 ]; then
    echo "Usage: $0 [--stime 'YYYY-MM-DD HH:MM:SS'] [--etime 'YYYY-MM-DD HH:MM:SS']" >&2
    exit 1
fi

eval set -- "$options"

while true; do
    case "$1" in
        --stime)
            START_DATE="$2"
            START_EPOCH=$(date -d "$START_DATE" +%s 2>/dev/null)
            if [ $? -ne 0 ]; then
                echo "Error: Invalid start time format." >&2
                exit 1
            fi
            shift 2
            ;;
        --etime)
            END_DATE="$2"
            END_EPOCH=$(date -d "$END_DATE" +%s 2>/dev/null)
            if [ $? -ne 0 ]; then
                echo "Error: Invalid end time format." >&2
                exit 1
            fi
            shift 2
            ;;
        --)
            shift
            break
            ;;
        *)
            echo "Internal error!" >&2
            exit 1
            ;;
    esac
done

# Process the stream
human_time=""
current_epoch=0

while IFS= read -r line; do
    if [[ "$line" =~ ^#([0-9]+)$ ]]; then
        current_epoch="${BASH_REMATCH[1]}"
        human_time=$(date -d "@$current_epoch" "+%Y-%m-%d %H:%M:%S" 2>/dev/null)
    else
        if [ -n "$human_time" ]; then
            # Apply time slice filtering based on the epoch boundaries
            if (( current_epoch >= START_EPOCH && current_epoch <= END_EPOCH )); then
                printf "%s | %s\n" "$human_time" "$line"
            fi
            human_time=""
        else
            # If there's no timestamp and a start time is set, we exclude it 
            # to keep the time slice pure. Otherwise, print as legacy.
            if [ $START_EPOCH -eq 0 ]; then
                printf "0000-00-00 00:00:00 | %s\n" "$line"
            fi
        fi
    fi
done

#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/func.sh"

declare -a processes_list

help

while true; do
    read -erp "scheduler> " cmd || break

    case "$cmd" in
        help|'?'|h)
            help
            ;;

        add|'a')
            add_process
            ;;

        run|'r')
            simulate
            ;;

        list|'ls')
          list_processes
          ;;

        exit|'q')
            echo "exit"
            break
            ;;
        clear)
            clear
            ;;
        "")
            continue
            ;;

        *)
            echo "Unknown command: $cmd"
            echo "Type 'help' for available commands."
            ;;
    esac
done

#!/usr/bin/env bash

source ./func.sh

declare -a processes_list

help

while true; do
    read -rp "scheduler> " cmd

    case "$cmd" in
        help|'?'|h)
            help
            ;;

        add|'a')
            add_process "${#processes_list[@]}"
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

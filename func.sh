#!/usr/bin/env bash

help() {
    cat <<'EOF'
Scheduler Shell - Available Commands

  help, h, ?     Show this help message
  add            Add a new process
  list, ls       List all processes
  run            Run the simulation
  exit           Exit the scheduler
  clear          Clear the shell
EOF
}



read_number() {
    # shellcheck disable=SC2034
    local -n array_ref="$1"
    local key="$2"
    local prompt="$3"
    local min="$4"
    local value

    while true; do
        read -erp "$prompt" value || return 1

        if [[ $value =~ ^[0-9]+$ ]] && ((value >= min)); then
            # shellcheck disable=SC2034
            array_ref["$key"]=$value
            return 0
        fi

        echo "Please enter a valid number (>= $min)."
    done
}

read_process() {
    # shellcheck disable=SC2034
    local -n process_ref="$1"

    local id used process_name

    while true; do
        used=false
        read -rp "Enter process ID: " id || return 1

        for process_name in "${processes_list[@]}"; do
            local -n existing_process="$process_name"

            if [[ ${existing_process[ID]} == "$id" ]]; then
                used=true
                unset -n existing_process
                break
            fi

            unset -n existing_process
        done

        if [[ $used == false ]]; then
            # shellcheck disable=SC2034
            process_ref[ID]=$id
            break
        fi

        echo "This ID is already used. Please enter another one."
    done

    read_number process_ref AT "Enter arrival time: " 0 || return 1
    read_number process_ref BT "Enter burst time: " 1 || return 1
    read_number process_ref PR "Enter priority: " 0 || return 1
}

add_process() {
    local process_name="p${#processes_list[@]}"

    declare -gA "$process_name"

    if ! read_process "$process_name"; then
        unset "$process_name"
        echo "Process not added."
        return 1
    fi

    processes_list+=("$process_name")

    echo "Process added successfully."
}




list_processes() {
    if ((${#processes_list[@]} == 0)); then
        echo "No processes found."
        return
    fi

    for ((i = 0; i < ${#processes_list[@]}; i++)); do
        local -n process="${processes_list[i]}"

        cat <<EOF
Process #$i
-----------
ID:       ${process[ID]}
Arrival:  ${process[AT]}
Burst:    ${process[BT]}
Priority: ${process[PR]}

EOF
    done
}

get_field() {
    local -n p="$1"
    printf '%s' "${p[$2]}"
}



simulate() {
    if ((${#processes_list[@]} == 0)); then
        echo "No processes found."
        return 1
    fi

    # Simulation counters
    local -i time=0
    local -i completed=0
    local -i total=${#processes_list[@]}

    # Process tracking
    local -A finished=()
    local -A CT=()
    local -A TAT=()
    local -A WT=()

    # Gantt Chart
    local -a gantt_process=()
    local -a gantt_start=()
    local -a gantt_end=()

    # Selection variables
    local name selected
    local -i i
    local -i at bt pr
    local -i best_priority best_burst
    local -i best_start
    local -i next_at
    local -i total_wt=0 total_tat=0

    # ==========================================
    # Simulation Loop
    # ==========================================

    while ((completed < total)); do

        selected=""
        best_priority=0
        best_burst=0

        # ======================================
        # 1. Select the best available process
        # ======================================

        for ((i = 0; i < total; i++)); do

            name="${processes_list[i]}"

            # Skip completed processes
            if [[ ${finished[$name]+wew} ]]; then
                continue
            fi

            at=$(get_field "$name" AT)

            # Skip processes that haven't arrived
            if ((at > time)); then
                continue
            fi

            pr=$(get_field "$name" PR)
            bt=$(get_field "$name" BT)

            # First available process
            if [[ -z $selected ]]; then
                selected=$name
                best_priority=$pr
                best_burst=$bt
                continue
            fi

            # Higher priority first (lower number)
            # If priorities tie, choose shortest burst
            if ((pr < best_priority ||
                 (pr == best_priority && bt < best_burst))); then

                selected=$name
                best_priority=$pr
                best_burst=$bt
            fi

        done

        # ======================================
        # 2. Handle CPU Idle Time
        # ======================================

        if [[ -z $selected ]]; then

            next_at=-1

            # Find the next arrival time
            for ((i = 0; i < total; i++)); do

                name="${processes_list[i]}"

                if [[ ${finished[$name]+yes} ]]; then
                    continue
                fi

                at=$(get_field "$name" AT)

                if ((next_at == -1 || at < next_at)); then
                    next_at=$at
                fi

            done

            # Record idle interval
            if ((next_at > time)); then

                gantt_process+=("IDLE")
                gantt_start+=("$time")
                gantt_end+=("$next_at")

                time=$next_at

            fi

            continue
        fi

        # ======================================
        # 3. Execute Selected Process
        # ======================================

        bt=$(get_field "$selected" BT)

        best_start=$time

        # Non-Preemptive execution
        time=$((time + bt))

        # Record execution
        gantt_process+=("$selected")
        gantt_start+=("$best_start")
        gantt_end+=("$time")

        # ======================================
        # 4. Calculate Statistics
        # ======================================

        at=$(get_field "$selected" AT)

        CT[$selected]=$time
        TAT[$selected]=$((time - at))
        WT[$selected]=$((TAT[$selected] - bt))

        total_wt=$((total_wt + WT[$selected]))
        total_tat=$((total_tat + TAT[$selected]))

        # Mark process as completed
        finished[$selected]=1
        completed=$((completed + 1))

    done

    # ==========================================
    # 5. Execution Sequence
    # ==========================================

    echo
    echo "========== Execution Sequence =========="

    for name in "${gantt_process[@]}"; do

        if [[ $name == "IDLE" ]]; then
            printf "IDLE "
        else
            printf "%s " "$(get_field "$name" ID)"
        fi

    done

    echo

    # ==========================================
    # 6. Gantt Chart
    # ==========================================

    echo
    echo "============== Gantt Chart =============="

    for ((i = 0; i < ${#gantt_process[@]}; i++)); do

        name="${gantt_process[i]}"

        if [[ $name == "IDLE" ]]; then

            printf "[ IDLE: %s - %s ] " \
                "${gantt_start[i]}" \
                "${gantt_end[i]}"

        else

            printf "[ %s: %s - %s ] " \
                "$(get_field "$name" ID)" \
                "${gantt_start[i]}" \
                "${gantt_end[i]}"

        fi

    done

    echo

    # ==========================================
    # 7. Process Statistics
    # ==========================================

    echo
    echo "============== Statistics ==============="

    printf "%-10s %-10s %-10s %-10s\n" \
        "Process" "CT" "TAT" "WT"

    for ((i = 0; i < total; i++)); do

        name="${processes_list[i]}"

        printf "%-10s %-10s %-10s %-10s\n" \
            "$(get_field "$name" ID)" \
            "${CT[$name]}" \
            "${TAT[$name]}" \
            "${WT[$name]}"

    done

    # ==========================================
    # 8. Averages
    # ==========================================

    echo
    echo "=============== Averages ================"

    awk -v sum="$total_wt" -v n="$total" \
        'BEGIN { printf "Average Waiting Time: %.2f\n", sum / n }'

    awk -v sum="$total_tat" -v n="$total" \
        'BEGIN { printf "Average Turnaround Time: %.2f\n", sum / n }'
}

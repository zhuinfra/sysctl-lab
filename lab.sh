#!/bin/bash

# sysctl-lab main script
# A hands-on lab to explore and understand Linux sysctl kernel parameters through experiments

set -e

# Colors for terminal output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Directories
EXPERIMENTS_DIR="experiments"
LOGS_DIR="logs"

# Create directories if they don't exist
mkdir -p "$EXPERIMENTS_DIR" "$LOGS_DIR"

# Log file
LOG_FILE="$LOGS_DIR/$(date +"%Y-%m-%d_%H-%M-%S").log"
touch "$LOG_FILE"

# Log function
log() {
    local message="$1"
    echo "[$(date +"%Y-%m-%d %H:%M:%S")] $message" >> "$LOG_FILE"
    echo -e "${BLUE}[$(date +"%H:%M:%S")]${NC} $message"
}

# Error function
error() {
    local message="$1"
    echo "[$(date +"%Y-%m-%d %H:%M:%S")] ERROR: $message" >> "$LOG_FILE"
    echo -e "${RED}ERROR:${NC} $message"
}

# Success function
success() {
    local message="$1"
    echo "[$(date +"%Y-%m-%d %H:%M:%S")] SUCCESS: $message" >> "$LOG_FILE"
    echo -e "${GREEN}SUCCESS:${NC} $message"
}

# Info function
info() {
    local message="$1"
    echo -e "${YELLOW}INFO:${NC} $message"
}

# Check if user is root
check_root() {
    if [ "$(id -u)" -ne 0 ]; then
        error "This script must be run as root"
        exit 1
    fi
}

# List all sysctl parameters
list_parameters() {
    log "Listing all sysctl parameters"
    echo -e "${BLUE}=== All sysctl parameters ===${NC}"
    sysctl -a | head -20
    echo "... (truncated)"
    echo "Total parameters: $(sysctl -a | wc -l)"
    echo
}

# Search for parameters
search_parameters() {
    read -p "Enter search term: " search_term
    log "Searching for parameters containing '$search_term'"
    echo -e "${BLUE}=== Parameters matching '$search_term' ===${NC}"
    sysctl -a | grep -i "$search_term"
    echo
}

# Show parameter details
show_parameter() {
    read -p "Enter parameter name: " param_name
    log "Showing details for parameter '$param_name'"
    echo -e "${BLUE}=== Details for '$param_name' ===${NC}"
    sysctl "$param_name" || error "Parameter not found"
    echo
    
    # Try to find documentation
    info "Searching for documentation..."
    grep -r "$param_name" /usr/share/doc || info "No documentation found"
    echo
}

# Modify parameter
modify_parameter() {
    read -p "Enter parameter name: " param_name
    read -p "Enter new value: " param_value
    
    log "Modifying parameter '$param_name' to '$param_value'"
    echo -e "${BLUE}=== Modifying parameter ===${NC}"
    
    # Save original value
    original_value=$(sysctl -n "$param_name" 2>/dev/null)
    if [ $? -ne 0 ]; then
        error "Parameter not found"
        return
    fi
    
    echo "Original value: $original_value"
    echo "New value: $param_value"
    
    # Apply new value
    sysctl -w "$param_name=$param_value"
    if [ $? -eq 0 ]; then
        success "Parameter modified successfully"
        
        # Save to experiment file
        exp_file="$EXPERIMENTS_DIR/$(date +"%Y-%m-%d_%H-%M-%S")_$param_name.txt"
        echo "Parameter: $param_name" > "$exp_file"
        echo "Original value: $original_value" >> "$exp_file"
        echo "New value: $param_value" >> "$exp_file"
        echo "Timestamp: $(date)" >> "$exp_file"
        
        success "Experiment saved to $exp_file"
    else
        error "Failed to modify parameter"
    fi
    echo
}

# Run predefined experiment
run_experiment() {
    echo -e "${BLUE}=== Available Experiments ===${NC}"
    echo "1. Memory Management (vm.swappiness)"
    echo "2. Network Performance (net.core.somaxconn)"
    echo "3. File System (fs.file-max)"
    echo "4. Process Scheduling (kernel.sched_autogroup_enabled)"
    echo "5. Exit"
    
    read -p "Enter experiment number: " exp_num
    
    case $exp_num in
        1)
            run_memory_experiment
            ;;
        2)
            run_network_experiment
            ;;
        3)
            run_filesystem_experiment
            ;;
        4)
            run_scheduling_experiment
            ;;
        5)
            return
            ;;
        *)
            error "Invalid experiment number"
            ;;
    esac
}

# Memory management experiment
run_memory_experiment() {
    log "Running memory management experiment"
    echo -e "${BLUE}=== Memory Management Experiment ===${NC}"
    echo "This experiment tests the effect of vm.swappiness on memory usage"
    
    # Get current value
    current_value=$(sysctl -n vm.swappiness)
    echo "Current vm.swappiness value: $current_value"
    
    # Test different values
    for value in 10 50 90; do
        echo -e "\nTesting vm.swappiness=$value"
        sysctl -w vm.swappiness=$value
        
        # Run memory test
        free -h
        echo "Running memory stress test..."
        stress-ng --vm 1 --vm-bytes 50% --timeout 10s 2>/dev/null || info "stress-ng not installed, skipping stress test"
        free -h
        
        # Save results
        exp_file="$EXPERIMENTS_DIR/$(date +"%Y-%m-%d_%H-%M-%S")_memory_$value.txt"
        echo "Experiment: Memory Management (vm.swappiness)" > "$exp_file"
        echo "Value: $value" >> "$exp_file"
        echo "Timestamp: $(date)" >> "$exp_file"
        free -h >> "$exp_file"
    done
    
    # Restore original value
    sysctl -w vm.swappiness=$current_value
    success "Experiment completed. Results saved in $EXPERIMENTS_DIR"
    echo
}

# Network performance experiment
run_network_experiment() {
    log "Running network performance experiment"
    echo -e "${BLUE}=== Network Performance Experiment ===${NC}"
    echo "This experiment tests the effect of net.core.somaxconn on network connections"
    
    # Get current value
    current_value=$(sysctl -n net.core.somaxconn)
    echo "Current net.core.somaxconn value: $current_value"
    
    # Test different values
    for value in 128 1024 4096; do
        echo -e "\nTesting net.core.somaxconn=$value"
        sysctl -w net.core.somaxconn=$value
        
        # Run network test
        echo "Testing network performance..."
        ping -c 5 localhost | tail -3
        
        # Save results
        exp_file="$EXPERIMENTS_DIR/$(date +"%Y-%m-%d_%H-%M-%S")_network_$value.txt"
        echo "Experiment: Network Performance (net.core.somaxconn)" > "$exp_file"
        echo "Value: $value" >> "$exp_file"
        echo "Timestamp: $(date)" >> "$exp_file"
        ping -c 5 localhost | tail -3 >> "$exp_file"
    done
    
    # Restore original value
    sysctl -w net.core.somaxconn=$current_value
    success "Experiment completed. Results saved in $EXPERIMENTS_DIR"
    echo
}

# File system experiment
run_filesystem_experiment() {
    log "Running file system experiment"
    echo -e "${BLUE}=== File System Experiment ===${NC}"
    echo "This experiment tests the effect of fs.file-max on file handle limits"
    
    # Get current value
    current_value=$(sysctl -n fs.file-max)
    echo "Current fs.file-max value: $current_value"
    
    # Test different values
    for value in 100000 500000 1000000; do
        echo -e "\nTesting fs.file-max=$value"
        sysctl -w fs.file-max=$value
        
        # Check file handle usage
        echo "File handle usage:"
        cat /proc/sys/fs/file-nr
        
        # Save results
        exp_file="$EXPERIMENTS_DIR/$(date +"%Y-%m-%d_%H-%M-%S")_filesystem_$value.txt"
        echo "Experiment: File System (fs.file-max)" > "$exp_file"
        echo "Value: $value" >> "$exp_file"
        echo "Timestamp: $(date)" >> "$exp_file"
        cat /proc/sys/fs/file-nr >> "$exp_file"
    done
    
    # Restore original value
    sysctl -w fs.file-max=$current_value
    success "Experiment completed. Results saved in $EXPERIMENTS_DIR"
    echo
}

# Process scheduling experiment
run_scheduling_experiment() {
    log "Running process scheduling experiment"
    echo -e "${BLUE}=== Process Scheduling Experiment ===${NC}"
    echo "This experiment tests the effect of kernel.sched_autogroup_enabled on process scheduling"
    
    # Get current value
    current_value=$(sysctl -n kernel.sched_autogroup_enabled)
    echo "Current kernel.sched_autogroup_enabled value: $current_value"
    
    # Test different values
    for value in 0 1; do
        echo -e "\nTesting kernel.sched_autogroup_enabled=$value"
        sysctl -w kernel.sched_autogroup_enabled=$value
        
        # Run CPU stress test
        echo "Running CPU stress test..."
        stress-ng --cpu 2 --timeout 5s 2>/dev/null || info "stress-ng not installed, skipping stress test"
        
        # Save results
        exp_file="$EXPERIMENTS_DIR/$(date +"%Y-%m-%d_%H-%M-%S")_scheduling_$value.txt"
        echo "Experiment: Process Scheduling (kernel.sched_autogroup_enabled)" > "$exp_file"
        echo "Value: $value" >> "$exp_file"
        echo "Timestamp: $(date)" >> "$exp_file"
    done
    
    # Restore original value
    sysctl -w kernel.sched_autogroup_enabled=$current_value
    success "Experiment completed. Results saved in $EXPERIMENTS_DIR"
    echo
}

# Show experiment results
show_experiments() {
    log "Showing experiment results"
    echo -e "${BLUE}=== Saved Experiments ===${NC}"
    
    if [ -z "$(ls -A "$EXPERIMENTS_DIR")" ]; then
        info "No experiments found"
        echo
        return
    fi
    
    ls -la "$EXPERIMENTS_DIR"
    echo
    
    read -p "Enter experiment file name to view: " exp_file
    if [ -f "$EXPERIMENTS_DIR/$exp_file" ]; then
        echo -e "${BLUE}=== Experiment Details ===${NC}"
        cat "$EXPERIMENTS_DIR/$exp_file"
    else
        error "Experiment file not found"
    fi
    echo
}

# Main menu
main_menu() {
    clear
    echo -e "${GREEN}====================================${NC}"
    echo -e "${GREEN}       sysctl-lab - Main Menu       ${NC}"
    echo -e "${GREEN}====================================${NC}"
    echo -e "${BLUE}1.${NC} List all sysctl parameters"
    echo -e "${BLUE}2.${NC} Search for parameters"
    echo -e "${BLUE}3.${NC} Show parameter details"
    echo -e "${BLUE}4.${NC} Modify a parameter"
    echo -e "${BLUE}5.${NC} Run predefined experiments"
    echo -e "${BLUE}6.${NC} Show experiment results"
    echo -e "${BLUE}7.${NC} Exit"
    echo
}

# Main function
main() {
    log "Starting sysctl-lab"
    echo -e "${GREEN}Welcome to sysctl-lab!${NC}"
    echo "A hands-on lab to explore and understand Linux sysctl kernel parameters"
    echo
    check_root
    
    while true; do
        main_menu
        read -p "Enter your choice: " choice
        
        case $choice in
            1)
                list_parameters
                read -p "Press Enter to continue..."
                ;;
            2)
                search_parameters
                read -p "Press Enter to continue..."
                ;;
            3)
                show_parameter
                read -p "Press Enter to continue..."
                ;;
            4)
                modify_parameter
                read -p "Press Enter to continue..."
                ;;
            5)
                run_experiment
                read -p "Press Enter to continue..."
                ;;
            6)
                show_experiments
                read -p "Press Enter to continue..."
                ;;
            7)
                log "Exiting sysctl-lab"
                echo -e "${GREEN}Thank you for using sysctl-lab!${NC}"
                exit 0
                ;;
            *)
                error "Invalid choice"
                read -p "Press Enter to continue..."
                ;;
        esac
    done
}

# Run main function
main

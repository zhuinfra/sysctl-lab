# Makefile for sysctl-lab

.PHONY: help setup run clean

help:
	@echo "sysctl-lab: A hands-on lab to explore Linux sysctl parameters"
	@echo ""
	@echo "Available commands:"
	@echo "  make setup      - Set up the lab environment"
	@echo "  make run        - Start the lab interface"
	@echo "  make clean      - Clean up the lab environment"

setup:
	@echo "Setting up sysctl-lab environment..."
	@mkdir -p experiments logs
	@chmod +x lab.sh

run:
	@echo "Starting sysctl-lab interface..."
	@./lab.sh

clean:
	@echo "Cleaning up sysctl-lab environment..."
	@rm -rf experiments logs

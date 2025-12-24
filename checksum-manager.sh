#!/bin/bash
#
# Directory Checksum Manager
# Engineered by Andreas Huemmer [andreas.huemmer@adminsend.de]
# 
# Copyright (c) 2025 Andreas Huemmer
# Licensed under the MIT License
#
# Version: 1.0.0
# 
# Changelog:
# 1.0.0 - Initial release with multi-algorithm support
#
# Description: Comprehensive checksum management for directory trees
# using multiple hash algorithms (MD5, SHA1, SHA256, CRC32)
#

# Shell framework compliance - enforce proper error handling
set -euo pipefail

# Exit codes for batch operation support
readonly EXIT_SUCCESS=0
readonly EXIT_CHECKSUM_MISMATCH=1
readonly EXIT_MISSING_CHECKSUMS=2
readonly EXIT_INVALID_ARGS=3
readonly EXIT_UNSUPPORTED_ALGORITHM=4
readonly EXIT_MISSING_COMMANDS=5
readonly EXIT_FILESYSTEM_ERROR=6
readonly EXIT_INACCESSIBLE_DIRECTORY=7
readonly EXIT_PARTIAL_SUCCESS=8

# Global variables for configuration
ALGORITHM="sha256"  # Default algorithm
DIRECTORY=""
MODE="generate"     # generate, check
RENEW_MODE="none"   # none, renew, renewmissing
VERBOSE_LEVEL=0     # 0=normal, 1=simple verbose (-v), 2=detailed verbose (-vv)

# Statistics collection variables
TOTAL_FILES=0
PROCESSED_FILES=0
TOTAL_BYTES=0
PROCESSED_BYTES=0
ERROR_COUNT=0
MISMATCH_COUNT=0
MISSING_CHECKSUM_FILES=0
MISSING_CHECKSUM_DIRS=0
PROCESSED_DIRECTORIES=0
PROCESSED_CHECKSUM_FILES=0
EMPTY_DIRECTORIES=0
START_TIME=0
END_TIME=0

# Exit code management
CURRENT_EXIT_CODE=${EXIT_SUCCESS}

# Supported algorithms
readonly SUPPORTED_ALGORITHMS=("md5" "sha1" "sha256" "crc")

# Platform detection variables
PLATFORM=""
CHECKSUM_COMMAND=""
VERIFY_COMMAND=""

#
# Display usage information
#
usage() {
    cat << EOF
Directory Checksum Manager v1.0.0

Usage: $0 [OPTIONS] DIRECTORY

Generate and verify checksums for directory trees using multiple hash algorithms.

Options:
  --algorithm ALGO    Use specified hash algorithm (md5|sha1|sha256|crc, default: sha256)
  --check             Verify files against existing checksums
  --renew             Force regeneration of existing checksums  
  --renewmissing      Calculate only missing checksums, preserve existing ones
  -v                  Display simple verbose output (processed files and checksums)
  -vv                 Display detailed verbose output (comprehensive processing information)
  --help              Show this usage information

Exit Codes:
  0  Complete success - all operations completed without errors
  1  Checksum mismatches detected during verification
  2  Missing checksum files during verification
  3  Invalid command-line arguments provided
  4  Unsupported algorithm specified
  5  Required system commands missing
  6  File system errors (permission denied, disk full, I/O errors)
  7  Target directory does not exist or is inaccessible
  8  Partial success - some operations completed with recoverable errors

Examples:
  $0 /path/to/directory                    # Generate SHA256 checksums
  $0 --algorithm md5 /path/to/directory    # Generate MD5 checksums
  $0 --check /path/to/directory            # Verify existing checksums
  $0 --renew /path/to/directory            # Force regenerate all checksums
  $0 --renewmissing /path/to/directory     # Generate only missing checksums
  $0 -v /path/to/directory                 # Generate with simple verbose output
  $0 -vv /path/to/directory                # Generate with detailed verbose output

EOF
}

#
# Set exit code with priority logic
# Parameters: code (integer), reason (string)
#
set_exit_code() {
    local code=$1
    local reason=$2
    
    # Exit code priority logic - fatal errors take precedence
    if [[ $code -ge 3 && $code -le 7 ]]; then
        # Fatal errors (3-7) always override
        CURRENT_EXIT_CODE=$code
    elif [[ $CURRENT_EXIT_CODE -eq $EXIT_SUCCESS ]]; then
        # Only set if no previous error
        CURRENT_EXIT_CODE=$code
    elif [[ $code -eq $EXIT_CHECKSUM_MISMATCH || $code -eq $EXIT_MISSING_CHECKSUMS ]]; then
        # Verification errors take precedence over partial success
        if [[ $CURRENT_EXIT_CODE -eq $EXIT_PARTIAL_SUCCESS ]]; then
            CURRENT_EXIT_CODE=$code
        fi
    fi
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Exit code set to $code: $reason" >&2
    fi
}

#
# Exit with specified code and message
# Parameters: code (integer), message (string)
#
exit_with_code() {
    local code=$1
    local message=$2
    
    echo "Error: $message" >&2
    exit "$code"
}

#
# Validate algorithm selection
# Parameters: algorithm (string)
# Returns: 0 if valid, 1 if invalid
#
validate_algorithm() {
    local algorithm=$1
    
    for supported in "${SUPPORTED_ALGORITHMS[@]}"; do
        if [[ "$algorithm" == "$supported" ]]; then
            return 0
        fi
    done
    
    return 1
}

#
# Detect platform using uname -s
# Sets global PLATFORM variable
#
detect_platform() {
    local uname_output
    uname_output=$(uname -s 2>/dev/null) || {
        exit_with_code $EXIT_FILESYSTEM_ERROR "Failed to detect platform using uname -s"
    }
    
    case "$uname_output" in
        Linux)
            PLATFORM="linux"
            ;;
        Darwin)
            PLATFORM="macos"
            ;;
        *)
            exit_with_code $EXIT_UNSUPPORTED_ALGORITHM "Unsupported platform: $uname_output. Supported platforms: Linux, macOS"
            ;;
    esac
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Detected platform: $PLATFORM" >&2
    fi
}

#
# Get checksum filename for algorithm
# Parameters: algorithm (string)
# Returns: Filename string
#
get_checksum_filename() {
    local algorithm=$1
    
    case "$algorithm" in
        md5)
            echo "checksums.md5"
            ;;
        sha1)
            echo "checksums.sha1"
            ;;
        sha256)
            echo "checksums.sha256"
            ;;
        crc)
            echo "checksums.crc"
            ;;
        *)
            exit_with_code $EXIT_UNSUPPORTED_ALGORITHM "Unknown algorithm for filename: $algorithm"
            ;;
    esac
}

#
# Set algorithm commands based on platform and algorithm
# Parameters: algorithm (string), platform (string)
# Sets global CHECKSUM_COMMAND and VERIFY_COMMAND variables
#
set_algorithm_commands() {
    local algorithm=$1
    local platform=$2
    
    case "$platform" in
        linux)
            case "$algorithm" in
                md5)
                    CHECKSUM_COMMAND="md5sum"
                    VERIFY_COMMAND="md5sum -c"
                    ;;
                sha1)
                    CHECKSUM_COMMAND="sha1sum"
                    VERIFY_COMMAND="sha1sum -c"
                    ;;
                sha256)
                    CHECKSUM_COMMAND="sha256sum"
                    VERIFY_COMMAND="sha256sum -c"
                    ;;
                crc)
                    CHECKSUM_COMMAND="cksum"
                    VERIFY_COMMAND="cksum -c"
                    ;;
                *)
                    exit_with_code $EXIT_UNSUPPORTED_ALGORITHM "Unsupported algorithm for Linux: $algorithm"
                    ;;
            esac
            ;;
        macos)
            case "$algorithm" in
                md5)
                    CHECKSUM_COMMAND="md5"
                    VERIFY_COMMAND="md5"
                    ;;
                sha1)
                    CHECKSUM_COMMAND="shasum -a 1"
                    VERIFY_COMMAND="shasum -a 1 -c"
                    ;;
                sha256)
                    CHECKSUM_COMMAND="shasum -a 256"
                    VERIFY_COMMAND="shasum -a 256 -c"
                    ;;
                crc)
                    CHECKSUM_COMMAND="cksum"
                    VERIFY_COMMAND="cksum -c"
                    ;;
                *)
                    exit_with_code $EXIT_UNSUPPORTED_ALGORITHM "Unsupported algorithm for macOS: $algorithm"
                    ;;
            esac
            ;;
        *)
            exit_with_code $EXIT_UNSUPPORTED_ALGORITHM "Unsupported platform: $platform"
            ;;
    esac
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Checksum command: $CHECKSUM_COMMAND" >&2
        echo "Verify command: $VERIFY_COMMAND" >&2
    fi
}

#
# Validate that required checksum commands are available
# Parameters: algorithm (string)
# Returns: 0 if commands available, exits with error if not
#
validate_algorithm_commands() {
    local algorithm=$1
    
    # Extract base command from CHECKSUM_COMMAND (handle commands with arguments)
    local base_command
    base_command=$(echo "$CHECKSUM_COMMAND" | cut -d' ' -f1)
    
    if ! command -v "$base_command" >/dev/null 2>&1; then
        case "$PLATFORM" in
            linux)
                case "$algorithm" in
                    md5)
                        exit_with_code $EXIT_MISSING_COMMANDS "Required command 'md5sum' not found. Install coreutils package."
                        ;;
                    sha1)
                        exit_with_code $EXIT_MISSING_COMMANDS "Required command 'sha1sum' not found. Install coreutils package."
                        ;;
                    sha256)
                        exit_with_code $EXIT_MISSING_COMMANDS "Required command 'sha256sum' not found. Install coreutils package."
                        ;;
                    crc)
                        exit_with_code $EXIT_MISSING_COMMANDS "Required command 'cksum' not found. Install coreutils package."
                        ;;
                esac
                ;;
            macos)
                case "$algorithm" in
                    md5)
                        exit_with_code $EXIT_MISSING_COMMANDS "Required command 'md5' not found. This should be available by default on macOS."
                        ;;
                    sha1|sha256)
                        exit_with_code $EXIT_MISSING_COMMANDS "Required command 'shasum' not found. This should be available by default on macOS."
                        ;;
                    crc)
                        exit_with_code $EXIT_MISSING_COMMANDS "Required command 'cksum' not found. This should be available by default on macOS."
                        ;;
                esac
                ;;
        esac
    fi
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Command validation successful for algorithm: $algorithm" >&2
    fi
}

#
# Initialize statistics collection
#
init_statistics() {
    TOTAL_FILES=0
    PROCESSED_FILES=0
    TOTAL_BYTES=0
    PROCESSED_BYTES=0
    ERROR_COUNT=0
    MISMATCH_COUNT=0
    MISSING_CHECKSUM_FILES=0
    MISSING_CHECKSUM_DIRS=0
    PROCESSED_DIRECTORIES=0
    PROCESSED_CHECKSUM_FILES=0
    EMPTY_DIRECTORIES=0
    START_TIME=$(date +%s)
}

#
# Record file processing for statistics
# Parameters: file_path (string), file_size (bytes)
#
record_file_processed() {
    local file_path=$1
    local file_size=$2
    
    PROCESSED_FILES=$((PROCESSED_FILES + 1))
    PROCESSED_BYTES=$((PROCESSED_BYTES + file_size))
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Processed: $file_path ($file_size bytes)" >&2
    fi
}

#
# Calculate checksum for a single file
# Parameters: file_path (string), algorithm (string)
# Returns: Hash string using specified algorithm
#
calculate_file_hash() {
    local file_path=$1
    local algorithm=$2
    local hash_output
    local filename=$(basename "$file_path")
    
    # Skip checksum files and temp files
    case "$filename" in
        checksums.md5|checksums.sha1|checksums.sha256|checksums.crc|*.tmp)
            return 1
            ;;
    esac
    
    case "$PLATFORM" in
        linux)
            case "$algorithm" in
                md5)
                    hash_output=$(md5sum "$file_path" 2>/dev/null) || return 1
                    echo "$hash_output" | cut -d' ' -f1
                    ;;
                sha1)
                    hash_output=$(sha1sum "$file_path" 2>/dev/null) || return 1
                    echo "$hash_output" | cut -d' ' -f1
                    ;;
                sha256)
                    hash_output=$(sha256sum "$file_path" 2>/dev/null) || return 1
                    echo "$hash_output" | cut -d' ' -f1
                    ;;
                crc)
                    hash_output=$(cksum "$file_path" 2>/dev/null) || return 1
                    echo "$hash_output" | cut -d' ' -f1
                    ;;
            esac
            ;;
        macos)
            case "$algorithm" in
                md5)
                    hash_output=$(md5 -q "$file_path" 2>/dev/null) || return 1
                    echo "$hash_output"
                    ;;
                sha1)
                    hash_output=$(shasum -a 1 "$file_path" 2>/dev/null) || return 1
                    echo "$hash_output" | cut -d' ' -f1
                    ;;
                sha256)
                    hash_output=$(shasum -a 256 "$file_path" 2>/dev/null) || return 1
                    echo "$hash_output" | cut -d' ' -f1
                    ;;
                crc)
                    hash_output=$(cksum "$file_path" 2>/dev/null) || return 1
                    echo "$hash_output" | cut -d' ' -f1
                    ;;
            esac
            ;;
    esac
}

#
# Read existing checksum file and return associative array
# Parameters: checksum_file_path (string)
# Returns: Prints existing checksums in format "filename:hash"
#
read_existing_checksums() {
    local checksum_file_path=$1
    
    if [[ ! -f "$checksum_file_path" ]]; then
        return 0
    fi
    
    # Skip header lines and parse checksum entries
    while IFS= read -r line; do
        # Skip empty lines and comments
        if [[ -z "$line" || "$line" =~ ^# ]]; then
            continue
        fi
        
        # Parse checksum line: "hash  filename"
        if [[ "$line" =~ ^([a-fA-F0-9]+)[[:space:]]+(.+)$ ]]; then
            local hash="${BASH_REMATCH[1]}"
            local filename="${BASH_REMATCH[2]}"
            echo "$filename:$hash"
        fi
    done < "$checksum_file_path"
}

#
# Generate checksums for a directory
# Parameters: directory_path (string), algorithm (string), mode (full|renew|renewmissing)
# Returns: Exit code
#
generate_checksums() {
    local directory_path=$1
    local algorithm=$2
    local mode=$3
    local checksum_filename
    local checksum_file_path
    local temp_checksum_file
    
    checksum_filename=$(get_checksum_filename "$algorithm")
    checksum_file_path="$directory_path/$checksum_filename"
    temp_checksum_file="/tmp/checksum_temp_$$_$(date +%s)"
    
    # Validate write permissions for directory before proceeding
    if [[ ! -w "$directory_path" ]]; then
        echo "Error: No write permission for directory: $directory_path" >&2
        ERROR_COUNT=$((ERROR_COUNT + 1))
        set_exit_code $EXIT_FILESYSTEM_ERROR "No write permission for directory"
        return 0  # Don't return 1 as it would trigger set -e
    fi
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Processing directory: $directory_path" >&2
    fi
    
    # Increment directory counter
    PROCESSED_DIRECTORIES=$((PROCESSED_DIRECTORIES + 1))
    
    # Check if checksum file exists and handle based on mode
    if [[ -f "$checksum_file_path" && "$mode" == "none" ]]; then
        # Checksum file exists and we're not renewing - increment counter and skip
        PROCESSED_CHECKSUM_FILES=$((PROCESSED_CHECKSUM_FILES + 1))
        if [[ $VERBOSE_LEVEL -ge 2 ]]; then
            echo "Skipping directory (checksum file exists): $directory_path" >&2
        fi
        return 0
    fi
    
    # Read existing checksums for renewmissing mode
    declare -A existing_checksums
    if [[ "$mode" == "renewmissing" && -f "$checksum_file_path" ]]; then
        local temp_file="/tmp/existing_checksums_$$"
        read_existing_checksums "$checksum_file_path" > "$temp_file"
        
        while IFS=':' read -r filename hash; do
            existing_checksums["$filename"]="$hash"
        done < "$temp_file"
        
        rm -f "$temp_file"
    fi
    
    # Create checksum file header
    {
        echo "# Generated by Directory Checksum Manager"
        echo "# Algorithm: $(echo "$algorithm" | tr '[:lower:]' '[:upper:]')"
        echo "# Date: $(date '+%Y-%m-%d %H:%M:%S')"
        echo "#"
    } > "$temp_checksum_file"
    
    # Process files in directory
    local files_processed=0
    
    # Process each file
    set +o pipefail  # Temporarily disable pipefail for process substitution
    while IFS= read -r -d '' file_path; do
        # Skip if not a regular file
        if [[ ! -f "$file_path" ]]; then
            continue
        fi
        
        # Skip symbolic links by default
        if [[ -L "$file_path" ]]; then
            if [[ $VERBOSE_LEVEL -ge 2 ]]; then
                echo "Skipping symbolic link: $file_path" >&2
            fi
            continue
        fi
        
        local filename=$(basename "$file_path")
        local file_size
        
        # Get file size for statistics
        if file_size=$(stat -c%s "$file_path" 2>/dev/null); then
            # Linux stat
            :
        elif file_size=$(stat -f%z "$file_path" 2>/dev/null); then
            # macOS stat
            :
        else
            # Fallback using ls
            file_size=$(ls -l "$file_path" 2>/dev/null | awk '{print $5}')
            file_size=${file_size:-0}
        fi
        
        # Check if we should skip this file in renewmissing mode
        if [[ "$mode" == "renewmissing" && -n "${existing_checksums[$filename]:-}" ]]; then
            # File already has checksum, preserve it
            echo "${existing_checksums[$filename]}  $filename" >> "$temp_checksum_file"
            if [[ $VERBOSE_LEVEL -ge 2 ]]; then
                echo "Preserving existing checksum: $filename" >&2
            fi
            files_processed=$((files_processed + 1))
        else
            # Calculate new checksum (this will skip checksum files automatically)
            local hash
            if hash=$(calculate_file_hash "$file_path" "$algorithm"); then
                echo "$hash  $filename" >> "$temp_checksum_file"
                record_file_processed "$file_path" "$file_size"
                
                if [[ $VERBOSE_LEVEL -eq 1 ]]; then
                    # Simple verbose: show only filename and checksum
                    echo "$filename: $hash"
                elif [[ $VERBOSE_LEVEL -ge 2 ]]; then
                    # Detailed verbose: show comprehensive information
                    echo "Generated checksum: $filename ($hash)" >&2
                fi
                files_processed=$((files_processed + 1))
            else
                # File was skipped (likely a checksum file) or error occurred
                if [[ $VERBOSE_LEVEL -ge 2 ]]; then
                    case "$filename" in
                        checksums.md5|checksums.sha1|checksums.sha256|checksums.crc|*.tmp)
                            echo "Skipping checksum/temp file: $filename" >&2
                            ;;
                        *)
                            echo "Error calculating checksum for: $file_path" >&2
                            ERROR_COUNT=$((ERROR_COUNT + 1))
                            set_exit_code $EXIT_PARTIAL_SUCCESS "Error calculating checksum for file"
                            ;;
                    esac
                fi
            fi
        fi
    done < <(find "$directory_path" -maxdepth 1 \( -type f -o -type l \) -print0 2>/dev/null || true)
    set -o pipefail  # Re-enable pipefail
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Total files processed in directory: $files_processed" >&2
    fi
    
    # Only create checksum file if we processed files
    if [[ $files_processed -gt 0 ]]; then
        # Move temp file to final location
        if [[ $VERBOSE_LEVEL -ge 2 ]]; then
            echo "Moving temp file $temp_checksum_file to $checksum_file_path" >&2
        fi
        
        mv "$temp_checksum_file" "$checksum_file_path"
        local mv_result=$?
        
        if [[ $mv_result -eq 0 ]]; then
            # Successfully created checksum file - increment counter
            PROCESSED_CHECKSUM_FILES=$((PROCESSED_CHECKSUM_FILES + 1))
            if [[ $VERBOSE_LEVEL -ge 2 ]]; then
                echo "Created checksum file: $checksum_file_path ($files_processed files)" >&2
            fi
        else
            echo "Error: Failed to create checksum file: $checksum_file_path (mv returned $mv_result)" >&2
            rm -f "$temp_checksum_file" 2>/dev/null
            set_exit_code $EXIT_FILESYSTEM_ERROR "Failed to create checksum file"
            return 1
        fi
    else
        # Remove temp file if no files were processed - this is an empty directory
        rm -f "$temp_checksum_file" 2>/dev/null
        EMPTY_DIRECTORIES=$((EMPTY_DIRECTORIES + 1))
        if [[ $VERBOSE_LEVEL -ge 2 ]]; then
            echo "No files to process in directory: $directory_path" >&2
        fi
    fi
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Finished processing directory: $directory_path" >&2
    fi
    
    return 0
}

#
# Check if directory contains any regular files (excluding checksum files)
# Parameters: directory_path (string)
# Returns: 0 if directory has files, 1 if empty
#
directory_has_files() {
    local directory_path=$1
    local file_count=0
    
    # Count regular files, excluding checksum files and temp files
    while IFS= read -r -d '' file_path; do
        if [[ -f "$file_path" && ! -L "$file_path" ]]; then
            local filename=$(basename "$file_path")
            case "$filename" in
                checksums.md5|checksums.sha1|checksums.sha256|checksums.crc|*.tmp)
                    # Skip checksum and temp files
                    ;;
                *)
                    file_count=$((file_count + 1))
                    break  # Found at least one file, no need to continue
                    ;;
            esac
        fi
    done < <(find "$directory_path" -maxdepth 1 -type f -print0 2>/dev/null || true)
    
    if [[ $file_count -gt 0 ]]; then
        return 0  # Directory has files
    else
        return 1  # Directory is empty
    fi
}

#
# Record missing checksum for statistics
# Parameters: path (string), type (file|directory)
#
record_missing_checksum() {
    local path=$1
    local type=$2
    
    if [[ "$type" == "file" ]]; then
        MISSING_CHECKSUM_FILES=$((MISSING_CHECKSUM_FILES + 1))
    elif [[ "$type" == "directory" ]]; then
        MISSING_CHECKSUM_DIRS=$((MISSING_CHECKSUM_DIRS + 1))
    fi
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Missing checksum recorded: $path ($type)" >&2
    fi
}

#
# Verify single file against expected hash
# Parameters: file_path (string), expected_hash (string), algorithm (string)
# Returns: 0 if match, 1 if mismatch
#
verify_single_file() {
    local file_path=$1
    local expected_hash=$2
    local algorithm=$3
    
    # Calculate current hash
    local current_hash
    if current_hash=$(calculate_file_hash "$file_path" "$algorithm"); then
        if [[ "$current_hash" == "$expected_hash" ]]; then
            return 0  # Match
        else
            return 1  # Mismatch
        fi
    else
        # Error calculating hash
        return 2
    fi
}

#
# Verify checksums for a directory
# Parameters: directory_path (string), algorithm (string)
# Returns: Exit code (0=all valid, 1=mismatches found, 2=missing checksums)
#
verify_checksums() {
    local directory_path=$1
    local algorithm=$2
    local checksum_filename
    local checksum_file_path
    
    checksum_filename=$(get_checksum_filename "$algorithm")
    checksum_file_path="$directory_path/$checksum_filename"
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Verifying directory: $directory_path" >&2
    fi
    
    # Increment directory counter
    PROCESSED_DIRECTORIES=$((PROCESSED_DIRECTORIES + 1))
    
    # Check if checksum file exists
    local files_verified=0
    local mismatches_found=0
    local verification_errors=0
    
    if [[ ! -f "$checksum_file_path" ]]; then
        # Check if directory has any files (excluding checksum files)
        if directory_has_files "$directory_path"; then
            # Directory has files but no checksum file - show warning
            echo "Warning: Missing checksum file: $checksum_file_path"
            if [[ $VERBOSE_LEVEL -ge 2 ]]; then
                echo "Warning: Missing checksum file: $checksum_file_path" >&2
            fi
            record_missing_checksum "$directory_path" "directory"
            set_exit_code $EXIT_MISSING_CHECKSUMS "Missing checksum file"
        else
            # Directory is empty - suppress warning and track as empty directory
            EMPTY_DIRECTORIES=$((EMPTY_DIRECTORIES + 1))
            if [[ $VERBOSE_LEVEL -ge 2 ]]; then
                echo "Skipping empty directory: $directory_path" >&2
            fi
        fi
        # Don't return here - continue to process subdirectories
    else
        # Checksum file exists - increment counter and process it
        PROCESSED_CHECKSUM_FILES=$((PROCESSED_CHECKSUM_FILES + 1))
        # Read and verify each entry in checksum file
        while IFS= read -r line; do
            # Skip empty lines and comments
            if [[ -z "$line" || "$line" =~ ^# ]]; then
                continue
            fi
            
            # Parse checksum line: "hash  filename"
            if [[ "$line" =~ ^([a-fA-F0-9]+)[[:space:]]+(.+)$ ]] || [[ "$line" =~ ^([0-9]+)[[:space:]]+(.+)$ ]]; then
                local expected_hash="${BASH_REMATCH[1]}"
                local filename="${BASH_REMATCH[2]}"
                local file_path="$directory_path/$filename"
                
                if [[ ! -f "$file_path" ]]; then
                    echo "Warning: File missing: $file_path"
                    record_missing_checksum "$file_path" "file"
                    set_exit_code $EXIT_MISSING_CHECKSUMS "Missing file"
                    verification_errors=$((verification_errors + 1))
                    continue
                fi
                
                # Get file size for statistics
                local file_size
                if file_size=$(stat -c%s "$file_path" 2>/dev/null); then
                    # Linux stat
                    :
                elif file_size=$(stat -f%z "$file_path" 2>/dev/null); then
                    # macOS stat
                    :
                else
                    # Fallback using ls
                    file_size=$(ls -l "$file_path" 2>/dev/null | awk '{print $5}')
                    file_size=${file_size:-0}
                fi
                
                # Verify file
                local verify_result
                set +e  # Temporarily disable exit on error
                verify_single_file "$file_path" "$expected_hash" "$algorithm"
                verify_result=$?
                set -e  # Re-enable exit on error
                
                case $verify_result in
                    0)
                        # Match - record for statistics
                        record_file_processed "$file_path" "$file_size"
                        files_verified=$((files_verified + 1))
                        if [[ $VERBOSE_LEVEL -eq 1 ]]; then
                            # Simple verbose: show only filename and verification status
                            echo "$filename: OK"
                        elif [[ $VERBOSE_LEVEL -ge 2 ]]; then
                            # Detailed verbose: show comprehensive information
                            echo "Verified: $filename (OK)" >&2
                        fi
                        ;;
                    1)
                        # Mismatch
                        echo "Checksum mismatch: $file_path"
                        MISMATCH_COUNT=$((MISMATCH_COUNT + 1))
                        mismatches_found=$((mismatches_found + 1))
                        set_exit_code $EXIT_CHECKSUM_MISMATCH "Checksum mismatch detected"
                        if [[ $VERBOSE_LEVEL -eq 1 ]]; then
                            # Simple verbose: show only filename and mismatch status
                            echo "$filename: MISMATCH"
                        elif [[ $VERBOSE_LEVEL -ge 2 ]]; then
                            # Detailed verbose: show expected vs actual hashes
                            echo "Expected: $expected_hash" >&2
                            local current_hash
                            if current_hash=$(calculate_file_hash "$file_path" "$algorithm"); then
                                echo "Actual:   $current_hash" >&2
                            fi
                        fi
                        ;;
                    2)
                        # Error calculating hash
                        echo "Error verifying: $file_path"
                        ERROR_COUNT=$((ERROR_COUNT + 1))
                        verification_errors=$((verification_errors + 1))
                        set_exit_code $EXIT_PARTIAL_SUCCESS "Error verifying file"
                        ;;
                esac
            else
                if [[ $VERBOSE_LEVEL -ge 2 ]]; then
                    echo "Warning: Invalid checksum line format: $line" >&2
                fi
            fi
        done < "$checksum_file_path"
    fi
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Verification complete for directory: $directory_path" >&2
        echo "Files verified: $files_verified, Mismatches: $mismatches_found, Errors: $verification_errors" >&2
    fi
    
    # Return appropriate code based on results
    # Note: We don't return error codes here to avoid early script termination
    # The exit code is set via set_exit_code calls above
    return 0
}

#
# Process directory tree recursively
# Parameters: directory_path (string), operation_mode (generate|verify)
# Returns: Exit code
#
process_directory() {
    local directory_path=$1
    local operation_mode=$2
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Starting process_directory: $directory_path" >&2
    fi
    
    # Process current directory
    if [[ "$operation_mode" == "generate" ]]; then
        generate_checksums "$directory_path" "$ALGORITHM" "$RENEW_MODE"
    else
        verify_checksums "$directory_path" "$ALGORITHM"
        local verify_result=$?
        # The exit code is already set by verify_checksums via set_exit_code
        if [[ $VERBOSE_LEVEL -ge 2 ]]; then
            echo "Verification completed with result: $verify_result" >&2
        fi
    fi
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Looking for subdirectories in: $directory_path" >&2
    fi
    
    # Process subdirectories recursively
    local find_result=0
    set +o pipefail  # Temporarily disable pipefail for process substitution
    while IFS= read -r -d '' subdir; do
        if [[ $VERBOSE_LEVEL -ge 2 ]]; then
            echo "Found subdirectory: $subdir" >&2
        fi
        
        if [[ -d "$subdir" && -r "$subdir" ]]; then
            process_directory "$subdir" "$operation_mode"
        else
            if [[ $VERBOSE_LEVEL -ge 2 ]]; then
                echo "Skipping inaccessible directory: $subdir" >&2
            fi
            ERROR_COUNT=$((ERROR_COUNT + 1))
            set_exit_code $EXIT_PARTIAL_SUCCESS "Inaccessible directory encountered"
        fi
    done < <(find "$directory_path" -mindepth 1 -maxdepth 1 -type d -print0 2>/dev/null || true)
    set -o pipefail  # Re-enable pipefail
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Finished process_directory: $directory_path" >&2
    fi
    
    return 0
}

#
# Display statistics summary
# Parameters: operation_type (generate|verify)
#
display_statistics() {
    local operation_type=$1
    END_TIME=$(date +%s)
    local duration=$((END_TIME - START_TIME))
    
    echo
    echo "Operation Summary ($operation_type):"
    
    # Temporarily disable set -e for printf formatting
    set +e
    local formatted_files=$(printf "%'d" $PROCESSED_FILES 2>/dev/null)
    local formatted_bytes=$(printf "%'d" $PROCESSED_BYTES 2>/dev/null)
    set -e
    
    # Use formatted output if available, otherwise use plain numbers
    if [[ -n "$formatted_files" ]]; then
        echo "  Files processed: $formatted_files"
    else
        echo "  Files processed: $PROCESSED_FILES"
    fi
    
    # Format data size
    if [[ $PROCESSED_BYTES -gt 1073741824 ]]; then
        local size_gb=$((PROCESSED_BYTES / 1073741824))
        if [[ -n "$formatted_bytes" ]]; then
            echo "  Data processed: ${size_gb} GB ($formatted_bytes bytes)"
        else
            echo "  Data processed: ${size_gb} GB ($PROCESSED_BYTES bytes)"
        fi
    elif [[ $PROCESSED_BYTES -gt 1048576 ]]; then
        local size_mb=$((PROCESSED_BYTES / 1048576))
        if [[ -n "$formatted_bytes" ]]; then
            echo "  Data processed: ${size_mb} MB ($formatted_bytes bytes)"
        else
            echo "  Data processed: ${size_mb} MB ($PROCESSED_BYTES bytes)"
        fi
    else
        if [[ -n "$formatted_bytes" ]]; then
            echo "  Data processed: $formatted_bytes bytes"
        else
            echo "  Data processed: $PROCESSED_BYTES bytes"
        fi
    fi
    
    echo "  Compute time: ${duration} seconds"
    
    # Display directory and checksum file statistics
    echo "  Directories processed: $PROCESSED_DIRECTORIES"
    echo "  Checksum files processed: $PROCESSED_CHECKSUM_FILES"
    if [[ $EMPTY_DIRECTORIES -gt 0 ]]; then
        echo "  Empty directories: $EMPTY_DIRECTORIES"
    fi
    
    if [[ "$operation_type" == "verify" && ($MISSING_CHECKSUM_FILES -gt 0 || $MISSING_CHECKSUM_DIRS -gt 0) ]]; then
        echo "  Missing checksums: $MISSING_CHECKSUM_FILES files, $MISSING_CHECKSUM_DIRS directories"
    fi
    
    if [[ $ERROR_COUNT -gt 0 ]]; then
        echo "  Errors encountered: $ERROR_COUNT"
    fi
    
    if [[ $MISMATCH_COUNT -gt 0 ]]; then
        echo "  Checksum mismatches: $MISMATCH_COUNT"
    fi
}

#
# Parse command line arguments
#
parse_arguments() {
    local check_flag=false
    local renew_flag=false
    local renewmissing_flag=false
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            --algorithm)
                if [[ -z "${2:-}" ]]; then
                    exit_with_code $EXIT_INVALID_ARGS "Algorithm option requires a value"
                fi
                ALGORITHM="$2"
                shift 2
                ;;
            --check)
                check_flag=true
                shift
                ;;
            --renew)
                renew_flag=true
                shift
                ;;
            --renewmissing)
                renewmissing_flag=true
                shift
                ;;
            --verbose)
                VERBOSE_LEVEL=2  # For backward compatibility, --verbose maps to detailed verbose
                shift
                ;;
            -v)
                if [[ $VERBOSE_LEVEL -eq 1 ]]; then
                    VERBOSE_LEVEL=2  # -vv (detailed verbose)
                else
                    VERBOSE_LEVEL=1  # -v (simple verbose)
                fi
                shift
                ;;
            -vv)
                VERBOSE_LEVEL=2  # Detailed verbose
                shift
                ;;
            --help)
                usage
                exit $EXIT_SUCCESS
                ;;
            -*)
                exit_with_code $EXIT_INVALID_ARGS "Unknown option: $1"
                ;;
            *)
                if [[ -z "$DIRECTORY" ]]; then
                    DIRECTORY="$1"
                else
                    exit_with_code $EXIT_INVALID_ARGS "Multiple directories specified. Only one directory is allowed."
                fi
                shift
                ;;
        esac
    done
    
    # Validate required directory argument
    if [[ -z "$DIRECTORY" ]]; then
        exit_with_code $EXIT_INVALID_ARGS "Directory path is required"
    fi
    
    # Check mutual exclusivity of operation flags
    local flag_count=0
    if [[ $check_flag == true ]]; then
        flag_count=$((flag_count + 1))
    fi
    if [[ $renew_flag == true ]]; then
        flag_count=$((flag_count + 1))
    fi
    if [[ $renewmissing_flag == true ]]; then
        flag_count=$((flag_count + 1))
    fi
    
    if [[ $flag_count -gt 1 ]]; then
        exit_with_code $EXIT_INVALID_ARGS "Options --check, --renew, and --renewmissing are mutually exclusive"
    fi
    
    # Set operation mode
    if [[ $check_flag == true ]]; then
        MODE="check"
    elif [[ $renew_flag == true ]]; then
        MODE="generate"
        RENEW_MODE="renew"
    elif [[ $renewmissing_flag == true ]]; then
        MODE="generate"
        RENEW_MODE="renewmissing"
    else
        MODE="generate"
        RENEW_MODE="none"
    fi
}

#
# Validate system requirements and environment
#
validate_system_requirements() {
    # Check if we have write access to /tmp for temporary files
    if [[ ! -w "/tmp" ]]; then
        exit_with_code $EXIT_FILESYSTEM_ERROR "No write access to /tmp directory for temporary files"
    fi
    
    # Check if basic commands are available
    local required_commands=("find" "stat" "date" "basename" "dirname")
    for cmd in "${required_commands[@]}"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            exit_with_code $EXIT_MISSING_COMMANDS "Required system command '$cmd' not found"
        fi
    done
    
    # Validate that we can create temporary files
    local test_temp_file="/tmp/checksum_test_$$"
    if ! touch "$test_temp_file" 2>/dev/null; then
        exit_with_code $EXIT_FILESYSTEM_ERROR "Cannot create temporary files in /tmp"
    fi
    rm -f "$test_temp_file" 2>/dev/null
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "System requirements validation successful" >&2
    fi
}

#
# Validate input parameters
#
validate_input() {
    # Validate algorithm
    if ! validate_algorithm "$ALGORITHM"; then
        exit_with_code $EXIT_UNSUPPORTED_ALGORITHM "Unsupported algorithm: $ALGORITHM. Supported algorithms: ${SUPPORTED_ALGORITHMS[*]}"
    fi
    
    # Detect platform and set up commands
    detect_platform
    set_algorithm_commands "$ALGORITHM" "$PLATFORM"
    validate_algorithm_commands "$ALGORITHM"
    
    # Validate directory existence and accessibility
    if [[ ! -d "$DIRECTORY" ]]; then
        exit_with_code $EXIT_INACCESSIBLE_DIRECTORY "Directory does not exist: $DIRECTORY"
    fi
    
    if [[ ! -r "$DIRECTORY" ]]; then
        exit_with_code $EXIT_INACCESSIBLE_DIRECTORY "Directory is not readable: $DIRECTORY"
    fi
    
    # Convert to absolute path
    DIRECTORY=$(cd "$DIRECTORY" && pwd) || exit_with_code $EXIT_INACCESSIBLE_DIRECTORY "Cannot access directory: $DIRECTORY"
}

#
# Main function
#
main() {
    # Parse command line arguments
    parse_arguments "$@"
    
    # Validate system requirements
    validate_system_requirements
    
    # Validate input parameters
    validate_input
    
    # Initialize statistics
    init_statistics
    
    if [[ $VERBOSE_LEVEL -ge 2 ]]; then
        echo "Directory Checksum Manager v1.0.0"
        echo "Platform: $PLATFORM"
        echo "Algorithm: $ALGORITHM"
        echo "Mode: $MODE"
        echo "Directory: $DIRECTORY"
        echo "Checksum command: $CHECKSUM_COMMAND"
        if [[ "$RENEW_MODE" != "none" ]]; then
            echo "Renew mode: $RENEW_MODE"
        fi
        echo
    fi
    
    # Process directory tree
    set +e  # Temporarily disable exit on error
    if [[ "$MODE" == "check" ]]; then
        process_directory "$DIRECTORY" "verify"
    else
        process_directory "$DIRECTORY" "$MODE"
    fi
    set -e  # Re-enable exit on error
    
    # Show basic operation info for non-verbose mode
    if [[ $VERBOSE_LEVEL -eq 0 ]]; then
        echo "Checksum manager initialized successfully"
        echo "Algorithm: $ALGORITHM"
        echo "Mode: $MODE"
        echo "Directory: $DIRECTORY"
        if [[ "$RENEW_MODE" != "none" ]]; then
            echo "Renew mode: $RENEW_MODE"
        fi
    fi
    
    # Display final statistics
    if [[ "$MODE" == "check" ]]; then
        display_statistics "verify"
    else
        display_statistics "$MODE"
    fi
    
    # Exit with appropriate code
    exit $CURRENT_EXIT_CODE
}

# Execute main function with all arguments
main "$@"
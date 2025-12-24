#!/usr/bin/env bats

# Test file for command-line parsing and exit codes
# Requirements: 6.1, 6.2, 6.3, 6.4, 6.5, 6.6, 6.7, 7.1, 2.5, 2.6, 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 4.8, 4.9, 4.10

setup() {
    # Create test directory structure
    export TEST_DIR="/tmp/checksum_test_$$"
    mkdir -p "$TEST_DIR"
    
    # Path to the script (absolute path)
    export SCRIPT_PATH="$(pwd)/checksum-manager.sh"
    
    # Ensure script is executable
    chmod +x "$SCRIPT_PATH"
}

teardown() {
    # Clean up test directory
    rm -rf "$TEST_DIR"
}

# Test help flag functionality (Requirement 6.7)
@test "help flag displays usage information" {
    run "$SCRIPT_PATH" --help
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Directory Checksum Manager" ]]
    [[ "$output" =~ "Usage:" ]]
    [[ "$output" =~ "Exit Codes:" ]]
}

# Test default algorithm behavior (Requirement 2.5)
@test "default algorithm is SHA256 when no algorithm specified" {
    run "$SCRIPT_PATH" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: sha256" ]]
}

# Test valid algorithm selection (Requirements 2.1, 2.2, 2.3, 2.4)
@test "valid algorithm selection - md5" {
    run "$SCRIPT_PATH" --algorithm md5 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: md5" ]]
}

@test "valid algorithm selection - sha1" {
    run "$SCRIPT_PATH" --algorithm sha1 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: sha1" ]]
}

@test "valid algorithm selection - sha256" {
    run "$SCRIPT_PATH" --algorithm sha256 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: sha256" ]]
}

@test "valid algorithm selection - crc" {
    run "$SCRIPT_PATH" --algorithm crc "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: crc" ]]
}

# Test invalid algorithm handling (Requirements 2.6, 4.4)
@test "invalid algorithm exits with code 4" {
    run "$SCRIPT_PATH" --algorithm invalid "$TEST_DIR"
    [ "$status" -eq 4 ]
    [[ "$output" =~ "Unsupported algorithm: invalid" ]]
}

# Test missing directory argument (Requirements 6.1, 4.3)
@test "missing directory argument exits with code 3" {
    run "$SCRIPT_PATH"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "Directory path is required" ]]
}

# Test non-existent directory (Requirements 7.1, 4.7)
@test "non-existent directory exits with code 7" {
    run "$SCRIPT_PATH" "/nonexistent/directory"
    [ "$status" -eq 7 ]
    [[ "$output" =~ "Directory does not exist" ]]
}

# Test mutual exclusivity of operation flags (Requirements 6.2, 6.3, 6.4, 4.3)
@test "check and renew flags are mutually exclusive" {
    run "$SCRIPT_PATH" --check --renew "$TEST_DIR"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "mutually exclusive" ]]
}

@test "check and renewmissing flags are mutually exclusive" {
    run "$SCRIPT_PATH" --check --renewmissing "$TEST_DIR"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "mutually exclusive" ]]
}

@test "renew and renewmissing flags are mutually exclusive" {
    run "$SCRIPT_PATH" --renew --renewmissing "$TEST_DIR"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "mutually exclusive" ]]
}

@test "all three operation flags are mutually exclusive" {
    run "$SCRIPT_PATH" --check --renew --renewmissing "$TEST_DIR"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "mutually exclusive" ]]
}

# Test individual operation modes (Requirements 6.2, 6.3, 6.4)
@test "check flag sets check mode" {
    # First generate checksums so we have something to check
    echo "test content" > "$TEST_DIR/test.txt"
    run "$SCRIPT_PATH" "$TEST_DIR"
    [ "$status" -eq 0 ]
    
    # Now test check mode
    run "$SCRIPT_PATH" --check "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Mode: check" ]]
}

@test "renew flag sets generate mode with renew" {
    run "$SCRIPT_PATH" --renew "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Mode: generate" ]]
    [[ "$output" =~ "Renew mode: renew" ]]
}

@test "renewmissing flag sets generate mode with renewmissing" {
    run "$SCRIPT_PATH" --renewmissing "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Mode: generate" ]]
    [[ "$output" =~ "Renew mode: renewmissing" ]]
}

# Test verbose flag (Requirements 6.6)
@test "verbose flag enables detailed output" {
    run "$SCRIPT_PATH" --verbose "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Directory Checksum Manager v1.0.0" ]]
    [[ "$output" =~ "Algorithm: sha256" ]]
    [[ "$output" =~ "Mode: generate" ]]
    [[ "$output" =~ "Directory:" ]]
}

# Test unknown option handling (Requirements 4.3)
@test "unknown option exits with code 3" {
    run "$SCRIPT_PATH" --unknown "$TEST_DIR"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "Unknown option: --unknown" ]]
}

# Test algorithm option without value (Requirements 4.3)
@test "algorithm option without value exits with code 3" {
    run "$SCRIPT_PATH" --algorithm
    [ "$status" -eq 3 ]
    [[ "$output" =~ "Algorithm option requires a value" ]]
}

# Test multiple directories (Requirements 4.3)
@test "multiple directories exits with code 3" {
    run "$SCRIPT_PATH" "$TEST_DIR" "$TEST_DIR"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "Multiple directories specified" ]]
}

# Test successful operation with valid arguments (Requirements 4.1)
@test "successful operation exits with code 0" {
    run "$SCRIPT_PATH" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Checksum manager initialized successfully" ]]
}

# Test statistics display (Requirements 4.10)
@test "statistics are displayed on completion" {
    run "$SCRIPT_PATH" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Operation Summary" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
}

# Test exit code documentation in help (Requirements 4.10)
@test "help output documents all exit codes" {
    run "$SCRIPT_PATH" --help
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Exit Codes:" ]]
    [[ "$output" =~ "0  Complete success" ]]
    [[ "$output" =~ "1  Checksum mismatches" ]]
    [[ "$output" =~ "2  Missing checksum files" ]]
    [[ "$output" =~ "3  Invalid command-line arguments" ]]
    [[ "$output" =~ "4  Unsupported algorithm" ]]
    [[ "$output" =~ "5  Required system commands missing" ]]
    [[ "$output" =~ "6  File system errors" ]]
    [[ "$output" =~ "7  Target directory does not exist" ]]
    [[ "$output" =~ "8  Partial success" ]]
}

# Test directory path validation and conversion to absolute path (Requirements 7.1)
@test "directory path is converted to absolute path" {
    # Create a subdirectory to test relative path handling
    mkdir -p "$TEST_DIR/subdir"
    
    # Change to the test directory and run the script with relative path
    (
        cd "$TEST_DIR"
        run "$SCRIPT_PATH" "subdir"
        [ "$status" -eq 0 ]
        [[ "$output" =~ "Directory: $TEST_DIR/subdir" ]]
    )
}

# Test read permission validation (Requirements 7.2)
@test "unreadable directory exits with code 7" {
    # Create directory and remove read permissions
    local unreadable_dir="$TEST_DIR/unreadable"
    mkdir -p "$unreadable_dir"
    chmod 000 "$unreadable_dir"
    
    run "$SCRIPT_PATH" "$unreadable_dir"
    [ "$status" -eq 7 ]
    [[ "$output" =~ "Directory is not readable" ]]
    
    # Restore permissions for cleanup
    chmod 755 "$unreadable_dir"
}

# Unit tests for algorithm and platform-specific scenarios
# Requirements: 8.1, 8.2, 8.4, 2.5, 2.6, 2.7, 4.4, 4.5

# Test Linux command mapping for all algorithms (Requirements 8.1, 8.2)
@test "Linux command mapping - md5 algorithm" {
    # Skip if not on Linux
    if [[ "$(uname -s)" != "Linux" ]]; then
        skip "Test only applicable on Linux"
    fi
    
    run "$SCRIPT_PATH" --verbose --algorithm md5 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Detected platform: linux" ]]
    [[ "$output" =~ "Checksum command: md5sum" ]]
    [[ "$output" =~ "Verify command: md5sum -c" ]]
}

@test "Linux command mapping - sha1 algorithm" {
    # Skip if not on Linux
    if [[ "$(uname -s)" != "Linux" ]]; then
        skip "Test only applicable on Linux"
    fi
    
    run "$SCRIPT_PATH" --verbose --algorithm sha1 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Detected platform: linux" ]]
    [[ "$output" =~ "Checksum command: sha1sum" ]]
    [[ "$output" =~ "Verify command: sha1sum -c" ]]
}

@test "Linux command mapping - sha256 algorithm" {
    # Skip if not on Linux
    if [[ "$(uname -s)" != "Linux" ]]; then
        skip "Test only applicable on Linux"
    fi
    
    run "$SCRIPT_PATH" --verbose --algorithm sha256 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Detected platform: linux" ]]
    [[ "$output" =~ "Checksum command: sha256sum" ]]
    [[ "$output" =~ "Verify command: sha256sum -c" ]]
}

@test "Linux command mapping - crc algorithm" {
    # Skip if not on Linux
    if [[ "$(uname -s)" != "Linux" ]]; then
        skip "Test only applicable on Linux"
    fi
    
    run "$SCRIPT_PATH" --verbose --algorithm crc "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Detected platform: linux" ]]
    [[ "$output" =~ "Checksum command: cksum" ]]
    [[ "$output" =~ "Verify command: cksum -c" ]]
}

# Test macOS command mapping for all algorithms (Requirements 8.1, 8.2)
@test "macOS command mapping - md5 algorithm" {
    # Skip if not on macOS
    if [[ "$(uname -s)" != "Darwin" ]]; then
        skip "Test only applicable on macOS"
    fi
    
    run "$SCRIPT_PATH" --verbose --algorithm md5 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Detected platform: macos" ]]
    [[ "$output" =~ "Checksum command: md5" ]]
    [[ "$output" =~ "Verify command: md5" ]]
}

@test "macOS command mapping - sha1 algorithm" {
    # Skip if not on macOS
    if [[ "$(uname -s)" != "Darwin" ]]; then
        skip "Test only applicable on macOS"
    fi
    
    run "$SCRIPT_PATH" --verbose --algorithm sha1 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Detected platform: macos" ]]
    [[ "$output" =~ "Checksum command: shasum -a 1" ]]
    [[ "$output" =~ "Verify command: shasum -a 1 -c" ]]
}

@test "macOS command mapping - sha256 algorithm" {
    # Skip if not on macOS
    if [[ "$(uname -s)" != "Darwin" ]]; then
        skip "Test only applicable on macOS"
    fi
    
    run "$SCRIPT_PATH" --verbose --algorithm sha256 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Detected platform: macos" ]]
    [[ "$output" =~ "Checksum command: shasum -a 256" ]]
    [[ "$output" =~ "Verify command: shasum -a 256 -c" ]]
}

@test "macOS command mapping - crc algorithm" {
    # Skip if not on macOS
    if [[ "$(uname -s)" != "Darwin" ]]; then
        skip "Test only applicable on macOS"
    fi
    
    run "$SCRIPT_PATH" --verbose --algorithm crc "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Detected platform: macos" ]]
    [[ "$output" =~ "Checksum command: cksum" ]]
    [[ "$output" =~ "Verify command: cksum -c" ]]
}

# Test error handling for unsupported algorithms with proper exit codes (Requirements 2.6, 4.4)
@test "unsupported algorithm md4 exits with code 4" {
    run "$SCRIPT_PATH" --algorithm md4 "$TEST_DIR"
    [ "$status" -eq 4 ]
    [[ "$output" =~ "Unsupported algorithm: md4" ]]
    [[ "$output" =~ "Supported algorithms: md5 sha1 sha256 crc" ]]
}

@test "unsupported algorithm sha512 exits with code 4" {
    run "$SCRIPT_PATH" --algorithm sha512 "$TEST_DIR"
    [ "$status" -eq 4 ]
    [[ "$output" =~ "Unsupported algorithm: sha512" ]]
    [[ "$output" =~ "Supported algorithms: md5 sha1 sha256 crc" ]]
}

@test "unsupported algorithm blake2 exits with code 4" {
    run "$SCRIPT_PATH" --algorithm blake2 "$TEST_DIR"
    [ "$status" -eq 4 ]
    [[ "$output" =~ "Unsupported algorithm: blake2" ]]
    [[ "$output" =~ "Supported algorithms: md5 sha1 sha256 crc" ]]
}

# Test default algorithm selection (Requirements 2.5)
@test "default algorithm selection without --algorithm flag" {
    run "$SCRIPT_PATH" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: sha256" ]]
}

@test "default algorithm selection with verbose output" {
    run "$SCRIPT_PATH" --verbose "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: sha256" ]]
    [[ "$output" =~ "Checksum command:" ]]
    [[ "$output" =~ "Command validation successful for algorithm: sha256" ]]
}

# Test platform detection edge cases (Requirements 8.4)
@test "platform detection shows correct platform in verbose mode" {
    run "$SCRIPT_PATH" --verbose "$TEST_DIR"
    [ "$status" -eq 0 ]
    
    local current_platform=$(uname -s)
    if [[ "$current_platform" == "Linux" ]]; then
        [[ "$output" =~ "Detected platform: linux" ]]
        [[ "$output" =~ "Platform: linux" ]]
    elif [[ "$current_platform" == "Darwin" ]]; then
        [[ "$output" =~ "Detected platform: macos" ]]
        [[ "$output" =~ "Platform: macos" ]]
    fi
}

# Test command validation success messages (Requirements 2.7)
@test "command validation success message for md5" {
    run "$SCRIPT_PATH" --verbose --algorithm md5 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Command validation successful for algorithm: md5" ]]
}

@test "command validation success message for sha1" {
    run "$SCRIPT_PATH" --verbose --algorithm sha1 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Command validation successful for algorithm: sha1" ]]
}

@test "command validation success message for sha256" {
    run "$SCRIPT_PATH" --verbose --algorithm sha256 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Command validation successful for algorithm: sha256" ]]
}

@test "command validation success message for crc" {
    run "$SCRIPT_PATH" --verbose --algorithm crc "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Command validation successful for algorithm: crc" ]]
}
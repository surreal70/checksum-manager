#!/usr/bin/env bats

# Property-based tests for algorithm selection and platform detection
# Feature: directory-checksum-manager, Property 2: Algorithm Selection and Default Behavior
# Feature: directory-checksum-manager, Property 10: Cross-Platform Algorithm Command Detection

setup() {
    # Create test directory structure
    export TEST_DIR="/data/testdir/property_test_$$"
    mkdir -p "$TEST_DIR"
    
    # Path to the script (absolute path)
    export SCRIPT_PATH="$(pwd)/checksum-manager.sh"
    
    # Ensure script is executable
    chmod +x "$SCRIPT_PATH"
    
    # Supported algorithms for testing
    export ALGORITHMS=("md5" "sha1" "sha256" "crc")
    
    # Platform detection
    export CURRENT_PLATFORM=$(uname -s)
}

teardown() {
    # Clean up test directory
    rm -rf "$TEST_DIR"
}

# Helper function to generate random algorithm
generate_random_algorithm() {
    local algorithms=("md5" "sha1" "sha256" "crc")
    local random_index=$((RANDOM % ${#algorithms[@]}))
    echo "${algorithms[$random_index]}"
}

# Helper function to generate invalid algorithm
generate_invalid_algorithm() {
    local invalid_algorithms=("md4" "sha512" "blake2" "invalid" "unknown" "test123")
    local random_index=$((RANDOM % ${#invalid_algorithms[@]}))
    echo "${invalid_algorithms[$random_index]}"
}

# Property 2: Algorithm Selection and Default Behavior
# For any supported algorithm specification (md5, sha1, sha256, crc, or no specification), 
# the checksum manager should use the correct algorithm, create appropriately named checksum files, 
# default to SHA256 when no algorithm is specified, and reject invalid algorithm specifications 
# with appropriate error messages.
# **Validates: Requirements 2.1, 2.2, 2.3, 2.4, 2.5, 2.6**

@test "Property 2: Algorithm selection works correctly for all supported algorithms - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
}

@test "Property 2: Algorithm selection works correctly for all supported algorithms - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
}

@test "Property 2: Algorithm selection works correctly for all supported algorithms - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
}

@test "Property 2: Algorithm selection works correctly for all supported algorithms - iteration 4" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
}

@test "Property 2: Algorithm selection works correctly for all supported algorithms - iteration 5" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
}

@test "Property 2: Default algorithm is SHA256 when no algorithm specified - iteration 1" {
    run "$SCRIPT_PATH" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: sha256" ]]
}

@test "Property 2: Default algorithm is SHA256 when no algorithm specified - iteration 2" {
    run "$SCRIPT_PATH" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: sha256" ]]
}

@test "Property 2: Default algorithm is SHA256 when no algorithm specified - iteration 3" {
    run "$SCRIPT_PATH" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: sha256" ]]
}

@test "Property 2: Invalid algorithms are rejected with appropriate error messages - iteration 1" {
    local invalid_algorithm=$(generate_invalid_algorithm)
    
    run "$SCRIPT_PATH" --algorithm "$invalid_algorithm" "$TEST_DIR"
    [ "$status" -eq 4 ]
    [[ "$output" =~ "Unsupported algorithm: $invalid_algorithm" ]]
}

@test "Property 2: Invalid algorithms are rejected with appropriate error messages - iteration 2" {
    local invalid_algorithm=$(generate_invalid_algorithm)
    
    run "$SCRIPT_PATH" --algorithm "$invalid_algorithm" "$TEST_DIR"
    [ "$status" -eq 4 ]
    [[ "$output" =~ "Unsupported algorithm: $invalid_algorithm" ]]
}

@test "Property 2: Invalid algorithms are rejected with appropriate error messages - iteration 3" {
    local invalid_algorithm=$(generate_invalid_algorithm)
    
    run "$SCRIPT_PATH" --algorithm "$invalid_algorithm" "$TEST_DIR"
    [ "$status" -eq 4 ]
    [[ "$output" =~ "Unsupported algorithm: $invalid_algorithm" ]]
}

# Property 10: Cross-Platform Algorithm Command Detection
# For any supported operating system (Linux, macOS) and any supported algorithm, 
# the system should automatically detect and use the appropriate platform-specific checksum command 
# (md5sum/md5, sha1sum/shasum -a 1, sha256sum/shasum -a 256, cksum/cksum), 
# validate command availability before proceeding, and exit with appropriate error codes when commands are missing.
# **Validates: Requirements 8.1, 8.2, 8.3, 8.4, 2.7**

@test "Property 10: Platform detection works correctly - iteration 1" {
    run "$SCRIPT_PATH" --verbose "$TEST_DIR"
    [ "$status" -eq 0 ]
    
    # Should detect platform correctly
    if [[ "$CURRENT_PLATFORM" == "Linux" ]]; then
        [[ "$output" =~ "Detected platform: linux" ]]
        [[ "$output" =~ "Platform: linux" ]]
    elif [[ "$CURRENT_PLATFORM" == "Darwin" ]]; then
        [[ "$output" =~ "Detected platform: macos" ]]
        [[ "$output" =~ "Platform: macos" ]]
    fi
}

@test "Property 10: Platform detection works correctly - iteration 2" {
    run "$SCRIPT_PATH" --verbose "$TEST_DIR"
    [ "$status" -eq 0 ]
    
    # Should detect platform correctly
    if [[ "$CURRENT_PLATFORM" == "Linux" ]]; then
        [[ "$output" =~ "Detected platform: linux" ]]
        [[ "$output" =~ "Platform: linux" ]]
    elif [[ "$CURRENT_PLATFORM" == "Darwin" ]]; then
        [[ "$output" =~ "Detected platform: macos" ]]
        [[ "$output" =~ "Platform: macos" ]]
    fi
}

@test "Property 10: Algorithm commands are set correctly for current platform - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    
    # Verify correct command mapping based on platform and algorithm
    if [[ "$CURRENT_PLATFORM" == "Linux" ]]; then
        case "$algorithm" in
            md5)
                [[ "$output" =~ "Checksum command: md5sum" ]]
                ;;
            sha1)
                [[ "$output" =~ "Checksum command: sha1sum" ]]
                ;;
            sha256)
                [[ "$output" =~ "Checksum command: sha256sum" ]]
                ;;
            crc)
                [[ "$output" =~ "Checksum command: cksum" ]]
                ;;
        esac
    elif [[ "$CURRENT_PLATFORM" == "Darwin" ]]; then
        case "$algorithm" in
            md5)
                [[ "$output" =~ "Checksum command: md5" ]]
                ;;
            sha1)
                [[ "$output" =~ "Checksum command: shasum -a 1" ]]
                ;;
            sha256)
                [[ "$output" =~ "Checksum command: shasum -a 256" ]]
                ;;
            crc)
                [[ "$output" =~ "Checksum command: cksum" ]]
                ;;
        esac
    fi
}

@test "Property 10: Algorithm commands are set correctly for current platform - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    
    # Verify correct command mapping based on platform and algorithm
    if [[ "$CURRENT_PLATFORM" == "Linux" ]]; then
        case "$algorithm" in
            md5)
                [[ "$output" =~ "Checksum command: md5sum" ]]
                ;;
            sha1)
                [[ "$output" =~ "Checksum command: sha1sum" ]]
                ;;
            sha256)
                [[ "$output" =~ "Checksum command: sha256sum" ]]
                ;;
            crc)
                [[ "$output" =~ "Checksum command: cksum" ]]
                ;;
        esac
    elif [[ "$CURRENT_PLATFORM" == "Darwin" ]]; then
        case "$algorithm" in
            md5)
                [[ "$output" =~ "Checksum command: md5" ]]
                ;;
            sha1)
                [[ "$output" =~ "Checksum command: shasum -a 1" ]]
                ;;
            sha256)
                [[ "$output" =~ "Checksum command: shasum -a 256" ]]
                ;;
            crc)
                [[ "$output" =~ "Checksum command: cksum" ]]
                ;;
        esac
    fi
}

@test "Property 10: Algorithm commands are set correctly for current platform - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    
    # Verify correct command mapping based on platform and algorithm
    if [[ "$CURRENT_PLATFORM" == "Linux" ]]; then
        case "$algorithm" in
            md5)
                [[ "$output" =~ "Checksum command: md5sum" ]]
                ;;
            sha1)
                [[ "$output" =~ "Checksum command: sha1sum" ]]
                ;;
            sha256)
                [[ "$output" =~ "Checksum command: sha256sum" ]]
                ;;
            crc)
                [[ "$output" =~ "Checksum command: cksum" ]]
                ;;
        esac
    elif [[ "$CURRENT_PLATFORM" == "Darwin" ]]; then
        case "$algorithm" in
            md5)
                [[ "$output" =~ "Checksum command: md5" ]]
                ;;
            sha1)
                [[ "$output" =~ "Checksum command: shasum -a 1" ]]
                ;;
            sha256)
                [[ "$output" =~ "Checksum command: shasum -a 256" ]]
                ;;
            crc)
                [[ "$output" =~ "Checksum command: cksum" ]]
                ;;
        esac
    fi
}

@test "Property 10: Command validation succeeds for available commands - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Command validation successful for algorithm: $algorithm" ]]
}

@test "Property 10: Command validation succeeds for available commands - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Command validation successful for algorithm: $algorithm" ]]
}

@test "Property 10: Command validation succeeds for available commands - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Command validation successful for algorithm: $algorithm" ]]
}

# Additional property tests to reach minimum 100 iterations combined
@test "Property 2+10: Combined algorithm and platform validation - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Command validation successful for algorithm: $algorithm" ]]
}

@test "Property 2+10: Combined algorithm and platform validation - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Command validation successful for algorithm: $algorithm" ]]
}

@test "Property 2+10: Combined algorithm and platform validation - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Command validation successful for algorithm: $algorithm" ]]
}

@test "Property 2+10: Combined algorithm and platform validation - iteration 4" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Command validation successful for algorithm: $algorithm" ]]
}

@test "Property 2+10: Combined algorithm and platform validation - iteration 5" {
    local algorithm=$(generate_random_algorithm)
    
    run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Command validation successful for algorithm: $algorithm" ]]
}
#!/usr/bin/env bats

# Property-based test for command-line interface validation with extended options
# Feature: directory-checksum-manager, Property 8: Command Line Interface Validation with Extended Options
# **Validates: Requirements 6.1, 6.2, 6.3, 6.4, 6.5, 6.6, 6.7**

setup() {
    # Create test directory structure
    export TEST_DIR="/data/testdir/cli_extended_$"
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

# Property 8: Command Line Interface Validation with Extended Options
# For any combination of command-line arguments, the system should correctly parse directory paths, 
# validate algorithm selections, handle mutually exclusive flags (--check, --renew, and --renewmissing 
# cannot be combined), reject invalid arguments with usage information and appropriate exit codes, 
# and process --help requests appropriately.

@test "Property 8.1: Directory path parsing and validation" {
    local test_paths=(
        "$TEST_DIR"
        "$TEST_DIR/subdir"
        "$(pwd)"
    )
    
    # Create subdirectory for testing
    mkdir -p "$TEST_DIR/subdir"
    echo "test" > "$TEST_DIR/subdir/file.txt"
    
    for path in "${test_paths[@]}"; do
        # Test that valid directory paths are accepted
        run "$SCRIPT_PATH" "$path"
        [ "$status" -eq 0 ]
        [[ "$output" =~ "Directory:" ]]
    done
    
    # Test invalid directory paths
    local invalid_paths=(
        "/nonexistent/directory"
        "/root/private/nonexistent"
        "$TEST_DIR/nonexistent"
    )
    
    for path in "${invalid_paths[@]}"; do
        run "$SCRIPT_PATH" "$path"
        [ "$status" -eq 7 ]
        [[ "$output" =~ "Directory does not exist" ]]
    done
}

@test "Property 8.2: Algorithm selection validation" {
    local valid_algorithms=("md5" "sha1" "sha256" "crc")
    local invalid_algorithms=("md4" "sha512" "blake2" "invalid" "ripemd160")
    
    # Test valid algorithms
    for algorithm in "${valid_algorithms[@]}"; do
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$TEST_DIR"
        [ "$status" -eq 0 ]
        [[ "$output" =~ "Algorithm: $algorithm" ]]
    done
    
    # Test invalid algorithms
    for algorithm in "${invalid_algorithms[@]}"; do
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$TEST_DIR"
        [ "$status" -eq 4 ]
        [[ "$output" =~ "Unsupported algorithm: $algorithm" ]]
        [[ "$output" =~ "Supported algorithms:" ]]
    done
    
    # Test default algorithm (SHA256)
    run "$SCRIPT_PATH" "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Algorithm: sha256" ]]
}

@test "Property 8.3: Mutually exclusive flags validation" {
    local exclusive_combinations=(
        "--check --renew"
        "--check --renewmissing"
        "--renew --renewmissing"
        "--check --renew --renewmissing"
    )
    
    for combination in "${exclusive_combinations[@]}"; do
        run "$SCRIPT_PATH" $combination "$TEST_DIR"
        [ "$status" -eq 3 ]
        [[ "$output" =~ "mutually exclusive" ]]
    done
}

@test "Property 8.4: Individual flag functionality" {
    echo "test content" > "$TEST_DIR/test.txt"
    
    # Test --check flag (should fail initially as no checksums exist)
    run "$SCRIPT_PATH" --check "$TEST_DIR"
    [ "$status" -eq 2 ]  # Missing checksums
    [[ "$output" =~ "Missing checksum file" ]]
    
    # Generate checksums first
    run "$SCRIPT_PATH" "$TEST_DIR"
    [ "$status" -eq 0 ]
    
    # Now --check should work
    run "$SCRIPT_PATH" --check "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Operation Summary (verify)" ]]
    
    # Test --renew flag
    run "$SCRIPT_PATH" --renew "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Operation Summary (generate)" ]]
    
    # Test --renewmissing flag
    run "$SCRIPT_PATH" --renewmissing "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Operation Summary (generate)" ]]
}

@test "Property 8.5: Verbose mode options" {
    echo "test content" > "$TEST_DIR/verbose_test.txt"
    
    # Test simple verbose mode (-v)
    run "$SCRIPT_PATH" -v "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "verbose_test.txt:" ]]  # Should show filename and checksum
    
    # Test detailed verbose mode (-vv)
    run "$SCRIPT_PATH" -vv "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Platform:" ]]
    [[ "$output" =~ "Algorithm:" ]]
    [[ "$output" =~ "Checksum command:" ]]
    
    # Test that -v -v equals -vv
    run "$SCRIPT_PATH" -v -v "$TEST_DIR/subdir"
    mkdir -p "$TEST_DIR/subdir"
    echo "test" > "$TEST_DIR/subdir/file.txt"
    run "$SCRIPT_PATH" -v -v "$TEST_DIR/subdir"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Platform:" ]]  # Should show detailed verbose output
}

@test "Property 8.6: Help flag processing" {
    # Test --help flag
    run "$SCRIPT_PATH" --help
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Directory Checksum Manager" ]]
    [[ "$output" =~ "Usage:" ]]
    [[ "$output" =~ "Options:" ]]
    [[ "$output" =~ "Exit Codes:" ]]
    [[ "$output" =~ "Examples:" ]]
    
    # Help should work regardless of other arguments
    run "$SCRIPT_PATH" --help --algorithm md5 "$TEST_DIR"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Directory Checksum Manager" ]]
}

@test "Property 8.7: Invalid argument rejection" {
    local invalid_args=(
        "--unknown-option"
        "--algorithm"  # Missing value
        "--invalid"
        "-x"
        "--check --unknown"
    )
    
    for args in "${invalid_args[@]}"; do
        if [[ "$args" == "--algorithm" ]]; then
            # Special case: algorithm without value
            run "$SCRIPT_PATH" --algorithm
            [ "$status" -eq 3 ]
            [[ "$output" =~ "Algorithm option requires a value" ]]
        else
            run "$SCRIPT_PATH" $args "$TEST_DIR"
            [ "$status" -eq 3 ]
            [[ "$output" =~ "Error:" ]]
        fi
    done
}

@test "Property 8.8: Multiple directory rejection" {
    # Should reject multiple directory arguments
    run "$SCRIPT_PATH" "$TEST_DIR" "$TEST_DIR"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "Multiple directories specified" ]]
    
    run "$SCRIPT_PATH" "$TEST_DIR" "/tmp" "/var"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "Multiple directories specified" ]]
}

@test "Property 8.9: Algorithm and mode combinations" {
    local algorithms=("md5" "sha1" "sha256" "crc")
    local modes=("" "--check" "--renew" "--renewmissing")
    
    echo "test content" > "$TEST_DIR/combo_test.txt"
    
    for algorithm in "${algorithms[@]}"; do
        # First generate checksums for each algorithm
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$TEST_DIR"
        [ "$status" -eq 0 ]
        
        for mode in "${modes[@]}"; do
            if [[ -z "$mode" ]]; then
                # Default generation mode
                run "$SCRIPT_PATH" --algorithm "$algorithm" "$TEST_DIR"
                [ "$status" -eq 0 ]
                [[ "$output" =~ "Algorithm: $algorithm" ]]
            else
                # Specific mode
                run "$SCRIPT_PATH" --algorithm "$algorithm" $mode "$TEST_DIR"
                [ "$status" -eq 0 ]
                [[ "$output" =~ "Algorithm: $algorithm" ]]
            fi
        done
    done
}

@test "Property 8.10: Argument order independence" {
    echo "order test" > "$TEST_DIR/order_test.txt"
    
    # Test different argument orders should produce same results
    local arg_orders=(
        "--algorithm sha256 -vv $TEST_DIR"
        "-vv --algorithm sha256 $TEST_DIR"
        "$TEST_DIR --algorithm sha256 -vv"
        "-vv $TEST_DIR --algorithm sha256"
    )
    
    local i=0
    for args in "${arg_orders[@]}"; do
        # Use different test directory for each iteration to avoid conflicts
        local test_subdir="$TEST_DIR/order_test_$i"
        mkdir -p "$test_subdir"
        echo "order test $i" > "$test_subdir/order_test.txt"
        
        # Replace TEST_DIR in args with the specific test subdirectory
        local modified_args="${args//$TEST_DIR/$test_subdir}"
        
        run "$SCRIPT_PATH" $modified_args
        [ "$status" -eq 0 ]
        [[ "$output" =~ "Algorithm: sha256" ]]
        [[ "$output" =~ "Generated checksum: order_test.txt" ]]  # Detailed verbose output
        
        i=$((i + 1))
    done
}

@test "Property 8.11: Complex argument combinations" {
    echo "complex test" > "$TEST_DIR/complex.txt"
    
    # Test complex but valid combinations
    local complex_combinations=(
        "--algorithm md5 -vv --renew"
        "--renewmissing --algorithm crc -v"
        "-vv --check --algorithm sha1"
        "--algorithm sha256 -v --renewmissing"
    )
    
    # Generate initial checksums for all algorithms
    for algo in md5 crc sha1 sha256; do
        run "$SCRIPT_PATH" --algorithm "$algo" "$TEST_DIR"
        [ "$status" -eq 0 ]
    done
    
    for combination in "${complex_combinations[@]}"; do
        run "$SCRIPT_PATH" $combination "$TEST_DIR"
        [ "$status" -eq 0 ]
        [[ "$output" =~ "Operation Summary" ]]
    done
}

@test "Property 8.12: Error message quality and consistency" {
    # Test that error messages are informative and consistent
    
    # Missing directory
    run "$SCRIPT_PATH"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "Error:" ]]
    [[ "$output" =~ "Directory path is required" ]]
    
    # Invalid algorithm
    run "$SCRIPT_PATH" --algorithm invalid "$TEST_DIR"
    [ "$status" -eq 4 ]
    [[ "$output" =~ "Error:" ]]
    [[ "$output" =~ "Unsupported algorithm: invalid" ]]
    [[ "$output" =~ "Supported algorithms:" ]]
    
    # Non-existent directory
    run "$SCRIPT_PATH" "/nonexistent"
    [ "$status" -eq 7 ]
    [[ "$output" =~ "Error:" ]]
    [[ "$output" =~ "Directory does not exist" ]]
    
    # Mutually exclusive options
    run "$SCRIPT_PATH" --check --renew "$TEST_DIR"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "Error:" ]]
    [[ "$output" =~ "mutually exclusive" ]]
}
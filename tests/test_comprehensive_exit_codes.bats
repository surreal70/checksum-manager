#!/usr/bin/env bats

# Property-based test for comprehensive exit code behavior for batch operations
# Feature: directory-checksum-manager, Property 7: Comprehensive Exit Code Behavior for Batch Operations
# **Validates: Requirements 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 4.8, 4.9, 5.6**

setup() {
    # Create test directory structure
    export TEST_DIR="/data/testdir/exit_codes_$"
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

# Property 7: Comprehensive Exit Code Behavior for Batch Operations
# For any execution scenario (success, checksum mismatches, missing checksums, invalid arguments, 
# unsupported algorithms, missing commands, file system errors, inaccessible directories, 
# partial success), the checksum manager should exit with the appropriate specific exit code (0-8) 
# to enable reliable batch processing and automation.

@test "Property 7.1: Exit code 0 - Complete success scenarios" {
    # Test various successful operation scenarios
    local algorithms=("md5" "sha1" "sha256" "crc")
    local modes=("generate" "check" "renew" "renewmissing")
    
    for algorithm in "${algorithms[@]}"; do
        local test_dir="$TEST_DIR/success_${algorithm}"
        mkdir -p "$test_dir"
        echo "test content $algorithm" > "$test_dir/file1.txt"
        echo "more content $algorithm" > "$test_dir/file2.txt"
        
        # Test generation
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        [[ "$output" =~ "Operation Summary" ]]
        
        # Test verification of generated checksums
        run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        [[ "$output" =~ "Operation Summary" ]]
        
        # Test renew
        run "$SCRIPT_PATH" --renew --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        # Test renewmissing (should be no-op since all checksums exist)
        run "$SCRIPT_PATH" --renewmissing --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
    done
}

@test "Property 7.2: Exit code 1 - Checksum mismatch scenarios" {
    local algorithms=("md5" "sha1" "sha256" "crc")
    
    for algorithm in "${algorithms[@]}"; do
        local test_dir="$TEST_DIR/mismatch_${algorithm}"
        mkdir -p "$test_dir"
        echo "original content" > "$test_dir/file.txt"
        
        # Generate checksums
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        # Modify file to create mismatch
        echo "modified content" > "$test_dir/file.txt"
        
        # Verify should detect mismatch and exit with code 1
        run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 1 ]
        [[ "$output" =~ "Checksum mismatch" ]]
        [[ "$output" =~ "Operation Summary" ]]
        [[ "$output" =~ "Checksum mismatches: 1" ]]
    done
}

@test "Property 7.3: Exit code 2 - Missing checksum scenarios" {
    local algorithms=("md5" "sha1" "sha256" "crc")
    
    for algorithm in "${algorithms[@]}"; do
        local test_dir="$TEST_DIR/missing_${algorithm}"
        mkdir -p "$test_dir"
        echo "test content" > "$test_dir/file.txt"
        
        # Try to verify without generating checksums first
        run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 2 ]
        [[ "$output" =~ "Missing checksum file" ]]
        [[ "$output" =~ "Missing checksums:" ]]
    done
}

@test "Property 7.4: Exit code 3 - Invalid argument scenarios" {
    local invalid_args=(
        "--algorithm"                    # Missing algorithm value
        "--algorithm invalid"            # Invalid algorithm (should be code 4, but testing argument parsing)
        "--unknown-option"               # Unknown option
        "--check --renew"                # Mutually exclusive options
        "--check --renewmissing"         # Mutually exclusive options
        "--renew --renewmissing"         # Mutually exclusive options
        ""                               # Missing directory argument
    )
    
    for args in "${invalid_args[@]}"; do
        if [[ "$args" == "" ]]; then
            run "$SCRIPT_PATH"
        elif [[ "$args" == "--algorithm invalid" ]]; then
            # This should actually be exit code 4, skip for this test
            continue
        else
            run "$SCRIPT_PATH" $args "$TEST_DIR"
        fi
        
        # Should exit with code 3 for invalid arguments
        if [[ "$args" != "--algorithm invalid" ]]; then
            [ "$status" -eq 3 ]
            [[ "$output" =~ "Error:" ]]
        fi
    done
}

@test "Property 7.5: Exit code 4 - Unsupported algorithm scenarios" {
    local unsupported_algorithms=("md4" "sha512" "blake2" "invalid" "ripemd160")
    
    for algorithm in "${unsupported_algorithms[@]}"; do
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$TEST_DIR"
        [ "$status" -eq 4 ]
        [[ "$output" =~ "Unsupported algorithm: $algorithm" ]]
        [[ "$output" =~ "Supported algorithms:" ]]
    done
}

@test "Property 7.6: Exit code 7 - Inaccessible directory scenarios" {
    local inaccessible_paths=(
        "/nonexistent/directory"
        "/root/private"  # Assuming this doesn't exist or isn't readable
        "$TEST_DIR/nonexistent"
    )
    
    for path in "${inaccessible_paths[@]}"; do
        run "$SCRIPT_PATH" "$path"
        [ "$status" -eq 7 ]
        [[ "$output" =~ "Directory does not exist" || "$output" =~ "Directory is not readable" ]]
    done
    
    # Test unreadable directory
    local unreadable_dir="$TEST_DIR/unreadable"
    mkdir -p "$unreadable_dir"
    chmod 000 "$unreadable_dir"
    
    run "$SCRIPT_PATH" "$unreadable_dir"
    [ "$status" -eq 7 ]
    [[ "$output" =~ "Directory is not readable" ]]
    
    # Cleanup
    chmod 755 "$unreadable_dir"
    rmdir "$unreadable_dir"
}

@test "Property 7.7: Exit code 8 - Partial success scenarios" {
    # Create directory structure with mixed permissions
    local test_dir="$TEST_DIR/partial_success"
    mkdir -p "$test_dir/accessible" "$test_dir/inaccessible"
    echo "accessible content" > "$test_dir/accessible/file.txt"
    echo "inaccessible content" > "$test_dir/inaccessible/file.txt"
    
    # Make subdirectory inaccessible
    chmod 000 "$test_dir/inaccessible"
    
    # Should process accessible parts and report partial success
    run "$SCRIPT_PATH" "$test_dir"
    [ "$status" -eq 8 ]
    [[ "$output" =~ "Errors encountered:" ]]
    [[ "$output" =~ "Operation Summary" ]]
    
    # Cleanup
    chmod 755 "$test_dir/inaccessible"
}

@test "Property 7.8: Exit code priority logic - fatal errors take precedence" {
    # Test that fatal errors (codes 3-7) override operational errors
    
    # Test invalid algorithm (code 4) with non-existent directory (code 7)
    # Code 7 should take precedence as it's checked later
    run "$SCRIPT_PATH" --algorithm invalid "/nonexistent/path"
    [ "$status" -eq 4 ]  # Algorithm validation happens first
    
    # Test valid algorithm with non-existent directory
    run "$SCRIPT_PATH" --algorithm sha256 "/nonexistent/path"
    [ "$status" -eq 7 ]
}

@test "Property 7.9: Exit code consistency across algorithms" {
    local algorithms=("md5" "sha1" "sha256" "crc")
    
    # Test that same error conditions produce same exit codes regardless of algorithm
    for algorithm in "${algorithms[@]}"; do
        # Test non-existent directory
        run "$SCRIPT_PATH" --algorithm "$algorithm" "/nonexistent"
        [ "$status" -eq 7 ]
        
        # Test successful operation
        local test_dir="$TEST_DIR/consistency_${algorithm}"
        mkdir -p "$test_dir"
        echo "test" > "$test_dir/file.txt"
        
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
    done
}

@test "Property 7.10: Exit code documentation completeness" {
    # Verify that help output documents all exit codes (0-8)
    run "$SCRIPT_PATH" --help
    [ "$status" -eq 0 ]
    
    # Check that all exit codes are documented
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

@test "Property 7.11: Batch operation reliability" {
    # Test that exit codes enable reliable batch processing
    local test_dir="$TEST_DIR/batch_test"
    mkdir -p "$test_dir"
    echo "content" > "$test_dir/file.txt"
    
    # Successful generation should return 0
    run "$SCRIPT_PATH" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Successful verification should return 0
    run "$SCRIPT_PATH" --check "$test_dir"
    [ "$status" -eq 0 ]
    
    # Modify file and verify should return 1
    echo "modified" > "$test_dir/file.txt"
    run "$SCRIPT_PATH" --check "$test_dir"
    [ "$status" -eq 1 ]
    
    # Each exit code should be deterministic and consistent
    run "$SCRIPT_PATH" --check "$test_dir"
    [ "$status" -eq 1 ]  # Should be same as previous
}
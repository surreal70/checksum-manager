#!/usr/bin/env bats

# Property-based test for robust error handling with comprehensive exit codes
# Feature: directory-checksum-manager, Property 9: Robust Error Handling with Algorithm Validation
# **Validates: Requirements 7.1, 7.2, 7.3, 7.4, 7.5, 2.6, 2.7**

setup() {
    # Create test directory structure in /data/testdir as required
    export TEST_DIR="/data/testdir/error_handling_test_$$"
    mkdir -p "$TEST_DIR"
    
    # Path to the script (absolute path)
    export SCRIPT_PATH="$(pwd)/checksum-manager.sh"
    
    # Ensure script is executable
    chmod +x "$SCRIPT_PATH"
    
    # Create test data directory structure
    mkdir -p "$TEST_DIR/readable"
    mkdir -p "$TEST_DIR/writable"
    mkdir -p "$TEST_DIR/mixed_permissions"
    
    # Create test files
    echo "test content 1" > "$TEST_DIR/readable/file1.txt"
    echo "test content 2" > "$TEST_DIR/readable/file2.txt"
    echo "test content 3" > "$TEST_DIR/writable/file3.txt"
    echo "test content 4" > "$TEST_DIR/mixed_permissions/file4.txt"
}

teardown() {
    # Restore permissions before cleanup
    chmod -R 755 "$TEST_DIR" 2>/dev/null || true
    
    # Clean up test directory
    rm -rf "$TEST_DIR"
}

# Property 9: Robust Error Handling with Algorithm Validation
# For any error condition (non-existent directories, permission errors, missing system commands, 
# unsupported algorithms), the checksum manager should provide clear error messages, validate 
# algorithm support on the current platform, handle recoverable errors gracefully by continuing 
# with accessible files, exit with appropriate specific error codes, and distinguish between 
# fatal and recoverable errors.

@test "Property 9.1: Non-existent directory error handling" {
    # Test with multiple non-existent directory paths
    local test_paths=(
        "/nonexistent/directory/path"
        "/tmp/does_not_exist_$$"
        "/invalid/path/structure"
    )
    
    for path in "${test_paths[@]}"; do
        run "$SCRIPT_PATH" "$path"
        [ "$status" -eq 7 ]  # EXIT_INACCESSIBLE_DIRECTORY
        [[ "$output" =~ "Directory does not exist" ]]
        [[ "$output" =~ "$path" ]]
    done
}

@test "Property 9.2: Permission error handling - unreadable directory" {
    # Create directory and remove read permissions
    local unreadable_dir="$TEST_DIR/unreadable"
    mkdir -p "$unreadable_dir"
    chmod 000 "$unreadable_dir"
    
    run "$SCRIPT_PATH" "$unreadable_dir"
    [ "$status" -eq 7 ]  # EXIT_INACCESSIBLE_DIRECTORY
    [[ "$output" =~ "Directory is not readable" ]]
    
    # Restore permissions for cleanup
    chmod 755 "$unreadable_dir"
}

@test "Property 9.3: Permission error handling - write permission failures" {
    # Create a directory with files but no write permission
    local readonly_dir="$TEST_DIR/readonly"
    mkdir -p "$readonly_dir"
    echo "test content" > "$readonly_dir/test.txt"
    chmod 555 "$readonly_dir"  # Read and execute only, no write
    
    run "$SCRIPT_PATH" "$readonly_dir"
    [ "$status" -eq 6 ]  # EXIT_FILESYSTEM_ERROR
    [[ "$output" =~ "No write permission for directory" ]]
    
    # Restore permissions for cleanup
    chmod 755 "$readonly_dir"
}

@test "Property 9.4: Algorithm validation with unsupported algorithms" {
    local invalid_algorithms=(
        "md4"
        "sha512" 
        "blake2"
        "invalid"
        "unknown"
    )
    
    for algorithm in "${invalid_algorithms[@]}"; do
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$TEST_DIR/readable"
        [ "$status" -eq 4 ]  # EXIT_UNSUPPORTED_ALGORITHM
        [[ "$output" =~ "Unsupported algorithm: $algorithm" ]]
        [[ "$output" =~ "Supported algorithms:" ]]
    done
}

@test "Property 9.5: Platform-specific algorithm command validation" {
    # Test that algorithm commands are validated for current platform
    local supported_algorithms=("md5" "sha1" "sha256" "crc")
    
    for algorithm in "${supported_algorithms[@]}"; do
        run "$SCRIPT_PATH" --verbose --algorithm "$algorithm" "$TEST_DIR/readable"
        
        # Should succeed on supported platforms with available commands
        if [ "$status" -eq 0 ]; then
            [[ "$output" =~ "Command validation successful for algorithm: $algorithm" ]]
        elif [ "$status" -eq 5 ]; then
            # Missing command - should provide clear error message
            [[ "$output" =~ "Required command" ]]
            [[ "$output" =~ "not found" ]]
        fi
    done
}

@test "Property 9.6: Recoverable error handling - partial success" {
    # Create mixed permission scenario
    mkdir -p "$TEST_DIR/mixed/accessible"
    mkdir -p "$TEST_DIR/mixed/inaccessible"
    
    echo "accessible content" > "$TEST_DIR/mixed/accessible/file.txt"
    echo "inaccessible content" > "$TEST_DIR/mixed/inaccessible/file.txt"
    
    # Make one subdirectory inaccessible
    chmod 000 "$TEST_DIR/mixed/inaccessible"
    
    run "$SCRIPT_PATH" --verbose "$TEST_DIR/mixed"
    
    # Should continue with accessible files and report partial success
    [ "$status" -eq 8 ]  # EXIT_PARTIAL_SUCCESS
    [[ "$output" =~ "Errors encountered:" ]]
    [[ "$output" =~ "Skipping inaccessible directory" ]]
    
    # Should still process accessible files
    [[ "$output" =~ "accessible/file.txt" ]] || [[ "$output" =~ "Files processed: 1" ]]
    
    # Restore permissions for cleanup
    chmod 755 "$TEST_DIR/mixed/inaccessible"
}

@test "Property 9.7: Exit code priority logic - fatal errors take precedence" {
    # Test that fatal errors (codes 3-7) override other errors
    
    # Test invalid arguments (code 3) - should be fatal
    run "$SCRIPT_PATH" --invalid-flag "$TEST_DIR/readable"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "Unknown option" ]]
    
    # Test unsupported algorithm (code 4) - should be fatal  
    run "$SCRIPT_PATH" --algorithm invalid "$TEST_DIR/readable"
    [ "$status" -eq 4 ]
    [[ "$output" =~ "Unsupported algorithm" ]]
    
    # Test inaccessible directory (code 7) - should be fatal
    run "$SCRIPT_PATH" "/nonexistent"
    [ "$status" -eq 7 ]
    [[ "$output" =~ "Directory does not exist" ]]
}

@test "Property 9.8: Clear error messages for all error conditions" {
    # Test that all error conditions provide clear, specific error messages
    
    # Non-existent directory
    run "$SCRIPT_PATH" "/does/not/exist"
    [ "$status" -eq 7 ]
    [[ "$output" =~ "Error: Directory does not exist: /does/not/exist" ]]
    
    # Invalid algorithm
    run "$SCRIPT_PATH" --algorithm invalid "$TEST_DIR/readable"
    [ "$status" -eq 4 ]
    [[ "$output" =~ "Error: Unsupported algorithm: invalid" ]]
    
    # Missing directory argument
    run "$SCRIPT_PATH"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "Error: Directory path is required" ]]
    
    # Unknown option
    run "$SCRIPT_PATH" --unknown "$TEST_DIR/readable"
    [ "$status" -eq 3 ]
    [[ "$output" =~ "Error: Unknown option: --unknown" ]]
}

@test "Property 9.9: Atomic checksum file operations" {
    # Test that checksum file creation is atomic - either complete or not created
    
    # Create a scenario where checksum generation might be interrupted
    mkdir -p "$TEST_DIR/atomic_test"
    echo "test content" > "$TEST_DIR/atomic_test/file.txt"
    
    # Generate checksums normally first
    run "$SCRIPT_PATH" "$TEST_DIR/atomic_test"
    [ "$status" -eq 0 ]
    
    # Verify checksum file was created completely
    [ -f "$TEST_DIR/atomic_test/checksums.sha256" ]
    
    # Verify file has proper header and content
    local checksum_file="$TEST_DIR/atomic_test/checksums.sha256"
    grep -q "# Generated by Directory Checksum Manager" "$checksum_file"
    grep -q "# Algorithm: SHA256" "$checksum_file"
    grep -q "file.txt" "$checksum_file"
}

@test "Property 9.10: Symbolic link handling consistency" {
    # Test that symbolic links are handled consistently without causing errors
    
    mkdir -p "$TEST_DIR/symlink_test"
    echo "target content" > "$TEST_DIR/symlink_test/target.txt"
    
    # Create various types of symbolic links
    ln -s "target.txt" "$TEST_DIR/symlink_test/valid_link.txt"
    ln -s "/nonexistent/file" "$TEST_DIR/symlink_test/broken_link.txt"
    ln -s "." "$TEST_DIR/symlink_test/circular_link"
    
    run "$SCRIPT_PATH" --verbose "$TEST_DIR/symlink_test"
    [ "$status" -eq 0 ]  # Should succeed despite symbolic links
    
    # Should skip symbolic links and report in verbose mode
    [[ "$output" =~ "Skipping symbolic link" ]]
    
    # Should process regular files
    [[ "$output" =~ "target.txt" ]]
    
    # Should not include symbolic links in checksum file
    local checksum_file="$TEST_DIR/symlink_test/checksums.sha256"
    [ -f "$checksum_file" ]
    ! grep -q "valid_link.txt" "$checksum_file"
    ! grep -q "broken_link.txt" "$checksum_file"
    ! grep -q "circular_link" "$checksum_file"
    grep -q "target.txt" "$checksum_file"
}

@test "Property 9.11: Error recovery and continuation" {
    # Test that the system continues processing after recoverable errors
    
    mkdir -p "$TEST_DIR/recovery_test/good1"
    mkdir -p "$TEST_DIR/recovery_test/bad"
    mkdir -p "$TEST_DIR/recovery_test/good2"
    
    echo "good content 1" > "$TEST_DIR/recovery_test/good1/file1.txt"
    echo "bad content" > "$TEST_DIR/recovery_test/bad/file2.txt"
    echo "good content 2" > "$TEST_DIR/recovery_test/good2/file3.txt"
    
    # Make middle directory inaccessible
    chmod 000 "$TEST_DIR/recovery_test/bad"
    
    run "$SCRIPT_PATH" --verbose "$TEST_DIR/recovery_test"
    
    # Should report partial success
    [ "$status" -eq 8 ]  # EXIT_PARTIAL_SUCCESS
    
    # Should process accessible directories
    [[ "$output" =~ "good1" ]]
    [[ "$output" =~ "good2" ]]
    
    # Should report error for inaccessible directory
    [[ "$output" =~ "Skipping inaccessible directory" ]]
    [[ "$output" =~ "Errors encountered:" ]]
    
    # Should create checksum files for accessible directories
    [ -f "$TEST_DIR/recovery_test/good1/checksums.sha256" ]
    [ -f "$TEST_DIR/recovery_test/good2/checksums.sha256" ]
    
    # Restore permissions for cleanup
    chmod 755 "$TEST_DIR/recovery_test/bad"
}

@test "Property 9.12: Multiple error condition handling" {
    # Test handling of multiple error conditions with proper priority
    
    # Create scenario with multiple potential errors
    mkdir -p "$TEST_DIR/multi_error/accessible"
    mkdir -p "$TEST_DIR/multi_error/inaccessible"
    
    echo "content" > "$TEST_DIR/multi_error/accessible/file.txt"
    echo "content" > "$TEST_DIR/multi_error/inaccessible/file.txt"
    
    # Make one directory inaccessible
    chmod 000 "$TEST_DIR/multi_error/inaccessible"
    
    # Test with invalid algorithm (should take precedence as fatal error)
    run "$SCRIPT_PATH" --algorithm invalid "$TEST_DIR/multi_error"
    [ "$status" -eq 4 ]  # Fatal error takes precedence
    [[ "$output" =~ "Unsupported algorithm" ]]
    
    # Test with valid algorithm but permission issues
    run "$SCRIPT_PATH" --verbose "$TEST_DIR/multi_error"
    [ "$status" -eq 8 ]  # Partial success due to permission issues
    [[ "$output" =~ "Errors encountered:" ]]
    
    # Restore permissions for cleanup
    chmod 755 "$TEST_DIR/multi_error/inaccessible"
}
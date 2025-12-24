#!/usr/bin/env bats

# Property-based tests for checksum verification functionality
# Feature: directory-checksum-manager, Property 5: Comprehensive Checksum Verification with Algorithm Support
# Feature: directory-checksum-manager, Property 6: Comprehensive Statistics Collection for Verification
# Feature: directory-checksum-manager, Property 12: Algorithm-Specific Checksum File Round-Trip Consistency

setup() {
    # Create test directory structure
    export TEST_DIR="/data/testdir/verification_test_$$_$(date +%s)"
    mkdir -p "$TEST_DIR"
    
    # Path to the script (absolute path)
    export SCRIPT_PATH="$(pwd)/checksum-manager.sh"
    
    # Ensure script is executable
    chmod +x "$SCRIPT_PATH"
    
    # Supported algorithms for testing
    export ALGORITHMS=("md5" "sha1" "sha256" "crc")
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

# Helper function to create random directory structure with files
create_random_directory_structure() {
    local base_dir=$1
    local num_dirs=$((RANDOM % 3 + 1))  # 1-3 directories
    local num_files=$((RANDOM % 5 + 1))  # 1-5 files per directory
    
    # Create files in base directory
    for ((i=1; i<=num_files; i++)); do
        echo "Random content $RANDOM for file $i" > "$base_dir/file_$i.txt"
    done
    
    # Create subdirectories with files
    for ((i=1; i<=num_dirs; i++)); do
        local subdir="$base_dir/subdir_$i"
        mkdir -p "$subdir"
        local sub_files=$((RANDOM % 3 + 1))  # 1-3 files per subdirectory
        for ((j=1; j<=sub_files; j++)); do
            echo "Random subcontent $RANDOM for subfile ${i}_${j}" > "$subdir/subfile_${i}_${j}.txt"
        done
    done
}

# Helper function to get expected checksum filename
get_expected_checksum_filename() {
    local algorithm=$1
    case "$algorithm" in
        md5) echo "checksums.md5" ;;
        sha1) echo "checksums.sha1" ;;
        sha256) echo "checksums.sha256" ;;
        crc) echo "checksums.crc" ;;
    esac
}

# Helper function to modify file content (to create mismatches)
modify_file_content() {
    local file_path=$1
    echo "MODIFIED CONTENT $(date)" > "$file_path"
}

# Property 5: Comprehensive Checksum Verification with Algorithm Support
# For any directory tree with algorithm-specific checksum files, when using --check mode, 
# the system should verify all files against their checksums using the correct algorithm, 
# report any mismatches or changes, confirm when all files are intact, 
# and warn about missing checksum files for the specified algorithm.
# **Validates: Requirements 5.1, 5.2, 5.3, 5.4**

@test "Property 5: Verification succeeds when all files are intact - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/verify1"
    mkdir -p "$test_dir"
    
    # Create directory structure and generate checksums
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify checksums - should succeed
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Operation Summary (verify)" ]]
}

@test "Property 5: Verification detects file mismatches - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/verify2"
    mkdir -p "$test_dir"
    
    # Create files and generate checksums
    echo "original content 1" > "$test_dir/file1.txt"
    echo "original content 2" > "$test_dir/file2.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Modify one file to create mismatch
    modify_file_content "$test_dir/file1.txt"
    
    # Verify checksums - should detect mismatch
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 1 ]
    [[ "$output" =~ "Checksum mismatch" ]]
}

@test "Property 5: Verification warns about missing checksum files - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/verify3"
    mkdir -p "$test_dir"
    
    # Create files but no checksum file
    echo "content without checksum" > "$test_dir/file.txt"
    
    # Try to verify without checksum file
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 2 ]
    [[ "$output" =~ "Missing checksum file" ]] || [[ "$output" =~ "Warning: Missing checksum file" ]]
}

@test "Property 5: Verification uses correct algorithm - iteration 4" {
    local algorithm1=$(generate_random_algorithm)
    local algorithm2=$(generate_random_algorithm)
    
    # Ensure different algorithms
    while [ "$algorithm1" = "$algorithm2" ]; do
        algorithm2=$(generate_random_algorithm)
    done
    
    local test_dir="$TEST_DIR/verify4"
    mkdir -p "$test_dir"
    
    # Create files and generate checksums with first algorithm
    echo "algorithm test content" > "$test_dir/test.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm1" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify with same algorithm - should succeed
    run "$SCRIPT_PATH" --check --algorithm "$algorithm1" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Try to verify with different algorithm - should fail (missing checksum file)
    run "$SCRIPT_PATH" --check --algorithm "$algorithm2" "$test_dir"
    [ "$status" -eq 2 ]
}

@test "Property 5: Verification handles missing files - iteration 5" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/verify5"
    mkdir -p "$test_dir"
    
    # Create files and generate checksums
    echo "content 1" > "$test_dir/file1.txt"
    echo "content 2" > "$test_dir/file2.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Remove one file
    rm "$test_dir/file1.txt"
    
    # Verify checksums - should detect missing file
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 2 ]
    [[ "$output" =~ "Warning: File missing" ]]
}

# Property 6: Comprehensive Statistics Collection for Verification
# For any checksum verification operation, the system should accurately track and display 
# the number of files processed, total amount of data processed in bytes, compute time, 
# count of files or directories with missing checksums, and present this information 
# in a clear formatted summary upon completion.
# **Validates: Requirements 5.6, 3.4, 3.5, 3.6, 3.7, 3.8**

@test "Property 6: Verification statistics include file count - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/stats1"
    mkdir -p "$test_dir"
    
    # Create known number of files
    local expected_files=3
    for ((i=1; i<=expected_files; i++)); do
        echo "Content for verification file $i" > "$test_dir/file$i.txt"
    done
    
    # Generate checksums
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify and check statistics
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify statistics output contains file count
    [[ "$output" =~ "Files processed: $expected_files" ]] || [[ "$output" =~ "Files processed: ${expected_files}" ]]
}

@test "Property 6: Verification statistics include data volume - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/stats2"
    mkdir -p "$test_dir"
    
    # Create files with content
    echo "verification data content 1" > "$test_dir/file1.txt"
    echo "verification data content 2" > "$test_dir/file2.txt"
    
    # Generate checksums
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify and check statistics
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify statistics output contains data processed
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "bytes" ]]
}

@test "Property 6: Verification statistics include compute time - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/stats3"
    mkdir -p "$test_dir"
    
    echo "test content for timing verification" > "$test_dir/test.txt"
    
    # Generate checksums
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify and check statistics
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify statistics output contains compute time
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
}

@test "Property 6: Verification statistics include missing checksums count - iteration 4" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/stats4"
    mkdir -p "$test_dir/subdir"
    
    # Create files in root directory and generate checksums
    echo "root content" > "$test_dir/root.txt"
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Create files in subdirectory but don't generate checksums
    echo "sub content" > "$test_dir/subdir/sub.txt"
    
    # Verify - should report missing checksums in subdirectory
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 2 ]
    
    # Should include missing checksums in statistics
    [[ "$output" =~ "Missing checksums:" ]] || [[ "$output" =~ "Missing checksum file" ]]
}

@test "Property 6: Verification statistics summary format consistency - iteration 5" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/stats5"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    # Generate checksums
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify and check statistics format
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify statistics summary has consistent format
    [[ "$output" =~ "Operation Summary (verify):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
}

# Property 12: Algorithm-Specific Checksum File Round-Trip Consistency
# For any valid directory structure and any supported algorithm, generating checksums 
# with that algorithm and then immediately verifying them using the same algorithm 
# should result in successful verification with no mismatches reported, statistics should be 
# consistent between operations, and exit codes should reflect the success of both operations.
# **Validates: Requirements 1.1, 5.1**

@test "Property 12: Round-trip consistency for all algorithms - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/roundtrip1"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    # Generate checksums
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local generation_output="$output"
    
    # Immediately verify - should succeed
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local verification_output="$output"
    
    # Both operations should report success
    [[ "$generation_output" =~ "Operation Summary (generate)" ]]
    [[ "$verification_output" =~ "Operation Summary (verify)" ]]
}

@test "Property 12: Round-trip file count consistency - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/roundtrip2"
    mkdir -p "$test_dir"
    
    # Create known number of files
    local expected_files=4
    for ((i=1; i<=expected_files; i++)); do
        echo "Round-trip content $i" > "$test_dir/file$i.txt"
    done
    
    # Generate checksums
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local gen_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    # Verify checksums
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local ver_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    # File counts should match
    [ "$gen_files" -eq "$ver_files" ]
    [ "$gen_files" -eq "$expected_files" ]
}

@test "Property 12: Round-trip with subdirectories - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/roundtrip3"
    mkdir -p "$test_dir/sub1/sub2"
    
    # Create files at different levels
    echo "root content" > "$test_dir/root.txt"
    echo "sub1 content" > "$test_dir/sub1/sub1.txt"
    echo "sub2 content" > "$test_dir/sub1/sub2/sub2.txt"
    
    # Generate checksums
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify all checksum files were created
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    [ -f "$test_dir/$checksum_filename" ]
    [ -f "$test_dir/sub1/$checksum_filename" ]
    [ -f "$test_dir/sub1/sub2/$checksum_filename" ]
    
    # Verify checksums - should succeed
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
}

@test "Property 12: Round-trip consistency across different algorithms - iteration 4" {
    local algorithm1=$(generate_random_algorithm)
    local algorithm2=$(generate_random_algorithm)
    
    # Ensure different algorithms
    while [ "$algorithm1" = "$algorithm2" ]; do
        algorithm2=$(generate_random_algorithm)
    done
    
    local test_dir="$TEST_DIR/roundtrip4"
    mkdir -p "$test_dir"
    
    # Create same files for both algorithms
    echo "multi-algorithm content 1" > "$test_dir/file1.txt"
    echo "multi-algorithm content 2" > "$test_dir/file2.txt"
    
    # Test first algorithm round-trip
    run "$SCRIPT_PATH" --algorithm "$algorithm1" "$test_dir"
    [ "$status" -eq 0 ]
    
    run "$SCRIPT_PATH" --check --algorithm "$algorithm1" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Test second algorithm round-trip
    run "$SCRIPT_PATH" --algorithm "$algorithm2" "$test_dir"
    [ "$status" -eq 0 ]
    
    run "$SCRIPT_PATH" --check --algorithm "$algorithm2" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Both checksum files should exist
    local checksum_file1=$(get_expected_checksum_filename "$algorithm1")
    local checksum_file2=$(get_expected_checksum_filename "$algorithm2")
    
    [ -f "$test_dir/$checksum_file1" ]
    [ -f "$test_dir/$checksum_file2" ]
}

@test "Property 12: Round-trip with file modifications detection - iteration 5" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/roundtrip5"
    mkdir -p "$test_dir"
    
    # Create files and generate checksums
    echo "original content A" > "$test_dir/fileA.txt"
    echo "original content B" > "$test_dir/fileB.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # First verification should succeed
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Modify one file
    modify_file_content "$test_dir/fileA.txt"
    
    # Second verification should detect mismatch
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 1 ]
    [[ "$output" =~ "Checksum mismatch" ]]
}
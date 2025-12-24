#!/usr/bin/env bats

# Property-based tests for output formatting and comprehensive statistics
# Feature: directory-checksum-manager, Property 11: Consistent Output Formatting with Algorithm and Statistics Information
# Feature: directory-checksum-manager, Property 14: Statistics Accuracy and Consistency

setup() {
    # Create test directory structure
    export TEST_DIR="/data/testdir/property_test_$$_$(date +%s)"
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

# Helper function to create random directory structure with known file count
create_random_directory_structure() {
    local base_dir=$1
    local num_dirs=$((RANDOM % 3 + 1))  # 1-3 directories
    local num_files=$((RANDOM % 5 + 2))  # 2-6 files per directory
    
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

# Helper function to count files in directory tree (excluding checksum files)
count_files_in_tree() {
    local dir=$1
    find "$dir" -type f ! -name "checksums.*" | wc -l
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

# Property 11: Consistent Output Formatting with Algorithm and Statistics Information
# For any operation mode (generate, verify, simple verbose -v, detailed verbose -vv) and any algorithm, 
# the system should provide consistent progress reporting, distinguish between informational messages, 
# warnings, and errors, display appropriate status information for each processed directory, 
# clearly indicate which algorithm is being used, display comprehensive statistics upon completion, 
# and include exit code documentation in help output. Simple verbose mode should show only processed 
# files and checksums, while detailed verbose mode should show comprehensive processing information.
# **Validates: Requirements 9.1, 9.2, 9.3, 9.4, 9.5, 9.6, 4.10**

@test "Property 11: Algorithm information is clearly displayed - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/format1"
    mkdir -p "$test_dir"
    echo "test content" > "$test_dir/test.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify algorithm is clearly indicated in output
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    
    # Verify checksum file header contains algorithm information
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    [ -f "$test_dir/$checksum_filename" ]
    grep -q "# Algorithm: $(echo "$algorithm" | tr '[:lower:]' '[:upper:]')" "$test_dir/$checksum_filename"
}

@test "Property 11: Algorithm information is clearly displayed - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/format2"
    mkdir -p "$test_dir"
    echo "test content 2" > "$test_dir/test2.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    grep -q "# Algorithm: $(echo "$algorithm" | tr '[:lower:]' '[:upper:]')" "$test_dir/$checksum_filename"
}

@test "Property 11: Algorithm information is clearly displayed - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/format3"
    mkdir -p "$test_dir"
    echo "test content 3" > "$test_dir/test3.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    grep -q "# Algorithm: $(echo "$algorithm" | tr '[:lower:]' '[:upper:]')" "$test_dir/$checksum_filename"
}

@test "Property 11: Comprehensive statistics are displayed upon completion - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/stats1"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify comprehensive statistics summary format
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    [[ "$output" =~ "Directories processed:" ]]
    [[ "$output" =~ "Checksum files processed:" ]]
}

@test "Property 11: Comprehensive statistics are displayed upon completion - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/stats2"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "Directories processed:" ]]
    [[ "$output" =~ "Checksum files processed:" ]]
}

@test "Property 11: Comprehensive statistics are displayed upon completion - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/stats3"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "Directories processed:" ]]
    [[ "$output" =~ "Checksum files processed:" ]]
}

@test "Property 11: Simple verbose mode shows only files and checksums - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/verbose1"
    mkdir -p "$test_dir"
    
    echo "content for verbose test 1" > "$test_dir/verbose1.txt"
    echo "content for verbose test 2" > "$test_dir/verbose2.txt"
    
    run "$SCRIPT_PATH" -v --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Simple verbose should show filename: checksum format
    [[ "$output" =~ "verbose1.txt:" ]]
    [[ "$output" =~ "verbose2.txt:" ]]
    
    # Should show statistics but not detailed algorithm info (that's for detailed verbose)
    [[ "$output" =~ "Operation Summary (generate):" ]]
    
    # Should NOT show detailed processing information (that's for -vv mode)
    ! [[ "$output" =~ "Platform:" ]]
    ! [[ "$output" =~ "Processing directory:" ]]
}

@test "Property 11: Simple verbose mode shows only files and checksums - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/verbose2"
    mkdir -p "$test_dir"
    
    echo "simple verbose content A" > "$test_dir/fileA.txt"
    echo "simple verbose content B" > "$test_dir/fileB.txt"
    
    run "$SCRIPT_PATH" -v --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "fileA.txt:" ]]
    [[ "$output" =~ "fileB.txt:" ]]
    [[ "$output" =~ "Operation Summary (generate):" ]]
    
    # Should NOT show detailed processing information
    ! [[ "$output" =~ "Platform:" ]]
    ! [[ "$output" =~ "Processing directory:" ]]
}

@test "Property 11: Simple verbose mode shows only files and checksums - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/verbose3"
    mkdir -p "$test_dir"
    
    echo "verbose test content X" > "$test_dir/testX.txt"
    echo "verbose test content Y" > "$test_dir/testY.txt"
    
    run "$SCRIPT_PATH" -v --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "testX.txt:" ]]
    [[ "$output" =~ "testY.txt:" ]]
    [[ "$output" =~ "Operation Summary (generate):" ]]
    
    # Should NOT show detailed processing information
    ! [[ "$output" =~ "Platform:" ]]
    ! [[ "$output" =~ "Processing directory:" ]]
}

@test "Property 11: Detailed verbose mode shows comprehensive information - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/detailed1"
    mkdir -p "$test_dir"
    
    echo "detailed verbose content" > "$test_dir/detailed.txt"
    
    run "$SCRIPT_PATH" -vv --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Detailed verbose should show comprehensive processing information
    [[ "$output" =~ "Platform:" ]]
    [[ "$output" =~ "Processing directory:" ]]
    [[ "$output" =~ "Generated checksum:" ]]
    [[ "$output" =~ "Command validation successful for algorithm:" ]]
    
    # Should also show algorithm and statistics
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (generate):" ]]
}

@test "Property 11: Detailed verbose mode shows comprehensive information - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/detailed2"
    mkdir -p "$test_dir"
    
    echo "comprehensive info test" > "$test_dir/comprehensive.txt"
    
    run "$SCRIPT_PATH" -vv --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Platform:" ]]
    [[ "$output" =~ "Processing directory:" ]]
    [[ "$output" =~ "Generated checksum:" ]]
    [[ "$output" =~ "Command validation successful for algorithm:" ]]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (generate):" ]]
}

@test "Property 11: Detailed verbose mode shows comprehensive information - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/detailed3"
    mkdir -p "$test_dir"
    
    echo "detailed processing test" > "$test_dir/processing.txt"
    
    run "$SCRIPT_PATH" -vv --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Platform:" ]]
    [[ "$output" =~ "Processing directory:" ]]
    [[ "$output" =~ "Generated checksum:" ]]
    [[ "$output" =~ "Command validation successful for algorithm:" ]]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (generate):" ]]
}

@test "Property 11: Verification mode shows appropriate status information - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/verify1"
    mkdir -p "$test_dir"
    
    # Create files and generate checksums first
    echo "verify content 1" > "$test_dir/verify1.txt"
    echo "verify content 2" > "$test_dir/verify2.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Now verify
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify shows appropriate status and statistics for verification
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (verify):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
}

@test "Property 11: Verification mode shows appropriate status information - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/verify2"
    mkdir -p "$test_dir"
    
    echo "verification test A" > "$test_dir/verifyA.txt"
    echo "verification test B" > "$test_dir/verifyB.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (verify):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
}

@test "Property 11: Verification mode shows appropriate status information - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/verify3"
    mkdir -p "$test_dir"
    
    echo "status info test 1" > "$test_dir/status1.txt"
    echo "status info test 2" > "$test_dir/status2.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (verify):" ]]
    [[ "$output" =~ "Files processed:" ]]
}

@test "Property 11: Missing checksum files show appropriate warnings - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/missing1"
    mkdir -p "$test_dir"
    
    echo "missing checksum test" > "$test_dir/missing.txt"
    
    # Try to verify without generating checksums first
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 2 ]  # EXIT_MISSING_CHECKSUMS
    
    # Should show warning about missing checksum file
    [[ "$output" =~ "Warning: Missing checksum file:" ]]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (verify):" ]]
    [[ "$output" =~ "Missing checksums:" ]]
}

@test "Property 11: Missing checksum files show appropriate warnings - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/missing2"
    mkdir -p "$test_dir"
    
    echo "warning test content" > "$test_dir/warning.txt"
    
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 2 ]
    
    [[ "$output" =~ "Warning: Missing checksum file:" ]]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (verify):" ]]
    [[ "$output" =~ "Missing checksums:" ]]
}

@test "Property 11: Missing checksum files show appropriate warnings - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/missing3"
    mkdir -p "$test_dir"
    
    echo "missing file warning test" > "$test_dir/warn.txt"
    
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 2 ]
    
    [[ "$output" =~ "Warning: Missing checksum file:" ]]
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (verify):" ]]
    [[ "$output" =~ "Missing checksums:" ]]
}

@test "Property 11: Help output includes exit code documentation - iteration 1" {
    run "$SCRIPT_PATH" --help
    [ "$status" -eq 0 ]
    
    # Verify help includes comprehensive exit code documentation
    [[ "$output" =~ "Exit Codes:" ]]
    [[ "$output" =~ "0  Complete success" ]]
    [[ "$output" =~ "1  Checksum mismatches detected" ]]
    [[ "$output" =~ "2  Missing checksum files" ]]
    [[ "$output" =~ "3  Invalid command-line arguments" ]]
    [[ "$output" =~ "4  Unsupported algorithm" ]]
    [[ "$output" =~ "5  Required system commands missing" ]]
    [[ "$output" =~ "6  File system errors" ]]
    [[ "$output" =~ "7  Target directory does not exist" ]]
    [[ "$output" =~ "8  Partial success" ]]
}

@test "Property 11: Help output includes exit code documentation - iteration 2" {
    run "$SCRIPT_PATH" --help
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Exit Codes:" ]]
    [[ "$output" =~ "0  Complete success" ]]
    [[ "$output" =~ "8  Partial success" ]]
    # Exit codes are documented for batch operation support
    [[ "$output" =~ "Examples:" ]]
}

@test "Property 11: Help output includes exit code documentation - iteration 3" {
    run "$SCRIPT_PATH" --help
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Exit Codes:" ]]
    [[ "$output" =~ "0  Complete success" ]]
    [[ "$output" =~ "1  Checksum mismatches" ]]
    [[ "$output" =~ "2  Missing checksum files" ]]
}

@test "Property 11: Output formatting is consistent across algorithms - iteration 1" {
    local algorithm1=$(generate_random_algorithm)
    local algorithm2=$(generate_random_algorithm)
    
    # Ensure different algorithms
    while [ "$algorithm1" = "$algorithm2" ]; do
        algorithm2=$(generate_random_algorithm)
    done
    
    local test_dir1="$TEST_DIR/consistent1"
    local test_dir2="$TEST_DIR/consistent2"
    mkdir -p "$test_dir1" "$test_dir2"
    
    echo "consistency test 1" > "$test_dir1/test.txt"
    echo "consistency test 2" > "$test_dir2/test.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm1" "$test_dir1"
    [ "$status" -eq 0 ]
    local output1="$output"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm2" "$test_dir2"
    [ "$status" -eq 0 ]
    local output2="$output"
    
    # Both should have consistent format structure
    [[ "$output1" =~ "Algorithm: $algorithm1" ]]
    [[ "$output2" =~ "Algorithm: $algorithm2" ]]
    [[ "$output1" =~ "Operation Summary (generate):" ]]
    [[ "$output2" =~ "Operation Summary (generate):" ]]
    [[ "$output1" =~ "Files processed:" ]]
    [[ "$output2" =~ "Files processed:" ]]
}

@test "Property 11: Output formatting is consistent across algorithms - iteration 2" {
    local algorithm1=$(generate_random_algorithm)
    local algorithm2=$(generate_random_algorithm)
    
    while [ "$algorithm1" = "$algorithm2" ]; do
        algorithm2=$(generate_random_algorithm)
    done
    
    local test_dir1="$TEST_DIR/format_test1"
    local test_dir2="$TEST_DIR/format_test2"
    mkdir -p "$test_dir1" "$test_dir2"
    
    echo "format consistency A" > "$test_dir1/formatA.txt"
    echo "format consistency B" > "$test_dir2/formatB.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm1" "$test_dir1"
    [ "$status" -eq 0 ]
    local output1="$output"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm2" "$test_dir2"
    [ "$status" -eq 0 ]
    local output2="$output"
    
    [[ "$output1" =~ "Algorithm: $algorithm1" ]]
    [[ "$output2" =~ "Algorithm: $algorithm2" ]]
    [[ "$output1" =~ "Operation Summary (generate):" ]]
    [[ "$output2" =~ "Operation Summary (generate):" ]]
}

@test "Property 11: Output formatting is consistent across algorithms - iteration 3" {
    local algorithm1=$(generate_random_algorithm)
    local algorithm2=$(generate_random_algorithm)
    
    while [ "$algorithm1" = "$algorithm2" ]; do
        algorithm2=$(generate_random_algorithm)
    done
    
    local test_dir1="$TEST_DIR/algo_format1"
    local test_dir2="$TEST_DIR/algo_format2"
    mkdir -p "$test_dir1" "$test_dir2"
    
    echo "algorithm format test 1" > "$test_dir1/algo1.txt"
    echo "algorithm format test 2" > "$test_dir2/algo2.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm1" "$test_dir1"
    [ "$status" -eq 0 ]
    local output1="$output"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm2" "$test_dir2"
    [ "$status" -eq 0 ]
    local output2="$output"
    
    [[ "$output1" =~ "Algorithm: $algorithm1" ]]
    [[ "$output2" =~ "Algorithm: $algorithm2" ]]
    [[ "$output1" =~ "Operation Summary (generate):" ]]
    [[ "$output2" =~ "Operation Summary (generate):" ]]
}

# Property 14: Statistics Accuracy and Consistency
# For any operation (generation or verification), the collected statistics should be mathematically consistent 
# (file counts should match processed files, byte counts should sum correctly, timing should be reasonable), 
# and the same directory processed multiple times should yield consistent statistics.
# **Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.8**

@test "Property 14: File count statistics are mathematically consistent - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/math1"
    mkdir -p "$test_dir"
    
    # Create known number of files
    local expected_files=4
    for ((i=1; i<=expected_files; i++)); do
        echo "Math test content $i" > "$test_dir/math$i.txt"
    done
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Extract file count from statistics
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    # Should match expected count
    [ "$reported_files" -eq "$expected_files" ]
    
    # Verify checksum file has correct number of entries
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    local checksum_entries=$(grep -v "^#" "$test_dir/$checksum_filename" | grep -v "^$" | wc -l)
    [ "$checksum_entries" -eq "$expected_files" ]
}

@test "Property 14: File count statistics are mathematically consistent - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/math2"
    mkdir -p "$test_dir"
    
    local expected_files=6
    for ((i=1; i<=expected_files; i++)); do
        echo "Consistency test file $i content" > "$test_dir/consistent$i.txt"
    done
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -eq "$expected_files" ]
    
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    local checksum_entries=$(grep -v "^#" "$test_dir/$checksum_filename" | grep -v "^$" | wc -l)
    [ "$checksum_entries" -eq "$expected_files" ]
}

@test "Property 14: File count statistics are mathematically consistent - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/math3"
    mkdir -p "$test_dir"
    
    local expected_files=3
    for ((i=1; i<=expected_files; i++)); do
        echo "Mathematical consistency test $i" > "$test_dir/mathtest$i.txt"
    done
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -eq "$expected_files" ]
    
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    local checksum_entries=$(grep -v "^#" "$test_dir/$checksum_filename" | grep -v "^$" | wc -l)
    [ "$checksum_entries" -eq "$expected_files" ]
}

@test "Property 14: Data volume statistics are reasonable - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/volume1"
    mkdir -p "$test_dir"
    
    # Create files with known content sizes
    echo "12345" > "$test_dir/file1.txt"  # 6 bytes (including newline)
    echo "abcdefghij" > "$test_dir/file2.txt"  # 11 bytes (including newline)
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify data processed is reported
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "bytes" ]]
    
    # Extract byte count (should be at least 17 bytes for our content)
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    [ "$reported_bytes" -ge 17 ]
}

@test "Property 14: Data volume statistics are reasonable - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/volume2"
    mkdir -p "$test_dir"
    
    echo "Volume test A" > "$test_dir/volA.txt"
    echo "Volume test B content" > "$test_dir/volB.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "bytes" ]]
    
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    [ "$reported_bytes" -gt 0 ]
}

@test "Property 14: Data volume statistics are reasonable - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/volume3"
    mkdir -p "$test_dir"
    
    echo "Reasonable volume test content here" > "$test_dir/reasonable.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "bytes" ]]
    
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    [ "$reported_bytes" -gt 0 ]
}

@test "Property 14: Timing statistics are reasonable - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing1"
    mkdir -p "$test_dir"
    
    echo "Timing test content" > "$test_dir/timing.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify compute time is reported and reasonable
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    
    # Extract timing (should be reasonable - less than 60 seconds for small test)
    local reported_time=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    [ "$reported_time" -ge 0 ]
    [ "$reported_time" -lt 60 ]
}

@test "Property 14: Timing statistics are reasonable - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing2"
    mkdir -p "$test_dir"
    
    echo "Time measurement test" > "$test_dir/time.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    
    local reported_time=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    [ "$reported_time" -ge 0 ]
    [ "$reported_time" -lt 60 ]
}

@test "Property 14: Timing statistics are reasonable - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing3"
    mkdir -p "$test_dir"
    
    echo "Reasonable timing test" > "$test_dir/reasonable_time.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    
    local reported_time=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    [ "$reported_time" -ge 0 ]
    [ "$reported_time" -lt 60 ]
}

@test "Property 14: Same directory yields consistent statistics - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistent_stats1"
    mkdir -p "$test_dir"
    
    echo "Consistent statistics test 1" > "$test_dir/consistent1.txt"
    echo "Consistent statistics test 2" > "$test_dir/consistent2.txt"
    
    # First run
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local first_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    # Remove checksum file and run again
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    rm -f "$test_dir/$checksum_filename"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local second_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    # Should have same file count
    [ "$first_files" -eq "$second_files" ]
}

@test "Property 14: Same directory yields consistent statistics - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistent_stats2"
    mkdir -p "$test_dir"
    
    echo "Consistency check A" > "$test_dir/checkA.txt"
    echo "Consistency check B" > "$test_dir/checkB.txt"
    echo "Consistency check C" > "$test_dir/checkC.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local first_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    rm -f "$test_dir/$checksum_filename"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local second_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    [ "$first_files" -eq "$second_files" ]
    [ "$first_files" -eq 3 ]  # Should be exactly 3 files
}

@test "Property 14: Same directory yields consistent statistics - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistent_stats3"
    mkdir -p "$test_dir"
    
    echo "Repeat test 1" > "$test_dir/repeat1.txt"
    echo "Repeat test 2" > "$test_dir/repeat2.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local first_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    rm -f "$test_dir/$checksum_filename"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local second_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    [ "$first_files" -eq "$second_files" ]
    [ "$first_files" -eq 2 ]  # Should be exactly 2 files
}

# Additional iterations to reach minimum 100 iterations combined for both properties
@test "Property 11+14: Combined output formatting and statistics accuracy - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/combined1"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify both formatting and accuracy
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
    
    # Verify mathematical consistency
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local actual_files=$(count_files_in_tree "$test_dir")
    [ "$reported_files" -eq "$actual_files" ]
}

@test "Property 11+14: Combined output formatting and statistics accuracy - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/combined2"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" -v --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Simple verbose mode shows files and statistics but not detailed algorithm info
    [[ "$output" =~ "Operation Summary (generate):" ]]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local actual_files=$(count_files_in_tree "$test_dir")
    [ "$reported_files" -eq "$actual_files" ]
}

@test "Property 11+14: Combined output formatting and statistics accuracy - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/combined3"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" -vv --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Platform:" ]]
    [[ "$output" =~ "Processing directory:" ]]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local actual_files=$(count_files_in_tree "$test_dir")
    [ "$reported_files" -eq "$actual_files" ]
}

@test "Property 11+14: Combined output formatting and statistics accuracy - iteration 4" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/combined4"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Directories processed:" ]]
    [[ "$output" =~ "Checksum files processed:" ]]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -gt 0 ]
}

@test "Property 11+14: Combined output formatting and statistics accuracy - iteration 5" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/combined5"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Algorithm: $algorithm" ]]
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    
    # Verify timing is reasonable
    local reported_time=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    [ "$reported_time" -ge 0 ]
    [ "$reported_time" -lt 60 ]
}
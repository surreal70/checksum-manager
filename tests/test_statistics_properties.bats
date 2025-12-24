#!/usr/bin/env bats

# Property-based tests for statistics accuracy and consistency
# Feature: directory-checksum-manager, Property 14: Statistics Accuracy and Consistency

setup() {
    # Create test directory structure
    export TEST_DIR="/data/testdir/statistics_test_$_$(date +%s)"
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

# Helper function to create random directory structure with known file count
create_random_directory_structure() {
    local base_dir=$1
    local num_dirs=$((RANDOM % 4 + 1))  # 1-4 directories
    local num_files=$((RANDOM % 6 + 1))  # 1-6 files per directory
    
    # Create files in base directory
    for ((i=1; i<=num_files; i++)); do
        local content_size=$((RANDOM % 100 + 10))  # 10-109 characters
        local content=$(head -c "$content_size" /dev/urandom | base64 | tr -d '\n' | head -c "$content_size")
        echo "$content" > "$base_dir/file_$i.txt"
    done
    
    # Create subdirectories with files
    for ((i=1; i<=num_dirs; i++)); do
        local subdir="$base_dir/subdir_$i"
        mkdir -p "$subdir"
        local sub_files=$((RANDOM % 4 + 1))  # 1-4 files per subdirectory
        for ((j=1; j<=sub_files; j++)); do
            local content_size=$((RANDOM % 50 + 5))  # 5-54 characters
            local content=$(head -c "$content_size" /dev/urandom | base64 | tr -d '\n' | head -c "$content_size")
            echo "$content" > "$subdir/subfile_${i}_${j}.txt"
        done
    done
}

# Helper function to count files in directory tree (excluding checksum files)
count_files_in_tree() {
    local dir=$1
    find "$dir" -type f ! -name "checksums.*" | wc -l
}

# Helper function to calculate total bytes in directory tree (excluding checksum files)
calculate_total_bytes() {
    local dir=$1
    find "$dir" -type f ! -name "checksums.*" -exec stat -c %s {} \; 2>/dev/null | awk '{sum += $1} END {print sum+0}'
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

# Helper function to extract byte count from output (handles both comma and dot separators)
extract_byte_count() {
    local output="$1"
    local reported_bytes
    if [[ "$output" =~ Data\ processed:\ ([0-9,]+)\ bytes ]]; then
        reported_bytes=$(echo "${BASH_REMATCH[1]}" | tr -d ',')
    elif [[ "$output" =~ Data\ processed:\ ([0-9.]+)\ bytes ]]; then
        reported_bytes=$(echo "${BASH_REMATCH[1]}" | tr -d '.')
    else
        # Fallback to original method
        reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,.]* bytes' | sed 's/[,.]//g' | sed 's/bytes//')
    fi
    echo "$reported_bytes"
}

# Property 14: Statistics Accuracy and Consistency
# For any operation (generation or verification), the collected statistics should be mathematically consistent 
# (file counts should match processed files, byte counts should sum correctly, timing should be reasonable), 
# and the same directory processed multiple times should yield consistent statistics.
# **Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.8**

# File count accuracy tests (iterations 1-25)
@test "Property 14: File count accuracy - generation mode - iteration 1" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/filecount1"
    mkdir -p "$test_dir"
    
    # Create known number of files
    local expected_files=5
    for ((i=1; i<=expected_files; i++)); do
        echo "File count test content $i" > "$test_dir/file$i.txt"
    done
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Extract file count from statistics
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -eq "$expected_files" ]
    
    # Verify checksum file has correct number of entries
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    local checksum_entries=$(grep -v "^#" "$test_dir/$checksum_filename" | grep -v "^$" | wc -l)
    [ "$checksum_entries" -eq "$expected_files" ]
}

@test "Property 14: File count accuracy - generation mode - iteration 2" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/filecount2"
    mkdir -p "$test_dir"
    
    local expected_files=8
    for ((i=1; i<=expected_files; i++)); do
        echo "Generation file count test $i" > "$test_dir/gen$i.txt"
    done
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -eq "$expected_files" ]
    
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    local checksum_entries=$(grep -v "^#" "$test_dir/$checksum_filename" | grep -v "^$" | wc -l)
    [ "$checksum_entries" -eq "$expected_files" ]
}

@test "Property 14: File count accuracy - generation mode - iteration 3" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/filecount3"
    mkdir -p "$test_dir"
    
    local expected_files=3
    for ((i=1; i<=expected_files; i++)); do
        echo "Count accuracy test file $i" > "$test_dir/count$i.txt"
    done
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -eq "$expected_files" ]
    
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    local checksum_entries=$(grep -v "^#" "$test_dir/$checksum_filename" | grep -v "^$" | wc -l)
    [ "$checksum_entries" -eq "$expected_files" ]
}

@test "Property 14: File count accuracy - verification mode - iteration 4" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/filecount4"
    mkdir -p "$test_dir"
    
    local expected_files=6
    for ((i=1; i<=expected_files; i++)); do
        echo "Verification count test $i" > "$test_dir/verify$i.txt"
    done
    
    # Generate checksums first
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Now verify and check file count
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -eq "$expected_files" ]
}

@test "Property 14: File count accuracy - verification mode - iteration 5" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/filecount5"
    mkdir -p "$test_dir"
    
    local expected_files=4
    for ((i=1; i<=expected_files; i++)); do
        echo "Verify file count $i" > "$test_dir/vfile$i.txt"
    done
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -eq "$expected_files" ]
}

@test "Property 14: File count with subdirectories - iteration 6" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/filecount6"
    mkdir -p "$test_dir/sub1" "$test_dir/sub2"
    
    # Create files in root and subdirectories
    echo "root file 1" > "$test_dir/root1.txt"
    echo "root file 2" > "$test_dir/root2.txt"
    echo "sub1 file 1" > "$test_dir/sub1/sub1_1.txt"
    echo "sub1 file 2" > "$test_dir/sub1/sub1_2.txt"
    echo "sub2 file 1" > "$test_dir/sub2/sub2_1.txt"
    
    local expected_total_files=5
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -eq "$expected_total_files" ]
    
    # Verify each directory has correct checksum entries
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    local root_entries=$(grep -v "^#" "$test_dir/$checksum_filename" | grep -v "^$" | wc -l)
    local sub1_entries=$(grep -v "^#" "$test_dir/sub1/$checksum_filename" | grep -v "^$" | wc -l)
    local sub2_entries=$(grep -v "^#" "$test_dir/sub2/$checksum_filename" | grep -v "^$" | wc -l)
    
    [ "$root_entries" -eq 2 ]
    [ "$sub1_entries" -eq 2 ]
    [ "$sub2_entries" -eq 1 ]
}

@test "Property 14: File count with random structure - iteration 7" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/filecount7"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    local actual_files=$(count_files_in_tree "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -eq "$actual_files" ]
}

@test "Property 14: File count with random structure - iteration 8" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/filecount8"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    local actual_files=$(count_files_in_tree "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -eq "$actual_files" ]
}

@test "Property 14: File count consistency across algorithms - iteration 9" {
    local algorithm1=$(generate_random_algorithm)
    local algorithm2=$(generate_random_algorithm)
    
    # Ensure different algorithms
    while [ "$algorithm1" = "$algorithm2" ]; do
        algorithm2=$(generate_random_algorithm)
    done
    
    local test_dir="$TEST_DIR/filecount9"
    mkdir -p "$test_dir"
    
    # Create same files for both algorithms
    echo "consistency test 1" > "$test_dir/cons1.txt"
    echo "consistency test 2" > "$test_dir/cons2.txt"
    echo "consistency test 3" > "$test_dir/cons3.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm1" "$test_dir"
    [ "$status" -eq 0 ]
    local files1=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    run "$SCRIPT_PATH" --algorithm "$algorithm2" "$test_dir"
    [ "$status" -eq 0 ]
    local files2=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    # Both algorithms should report same file count
    [ "$files1" -eq "$files2" ]
    [ "$files1" -eq 3 ]
}

@test "Property 14: File count with renewmissing mode - iteration 10" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/filecount10"
    mkdir -p "$test_dir"
    
    # Create initial files and generate checksums
    echo "initial file 1" > "$test_dir/init1.txt"
    echo "initial file 2" > "$test_dir/init2.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local initial_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    # Add new files
    echo "new file 1" > "$test_dir/new1.txt"
    echo "new file 2" > "$test_dir/new2.txt"
    
    # Run renewmissing
    run "$SCRIPT_PATH" --renewmissing --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local final_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    # Should process only the new files
    [ "$initial_files" -eq 2 ]
    [ "$final_files" -eq 2 ]  # Only new files processed
    
    # But checksum file should have all 4 files
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    local total_entries=$(grep -v "^#" "$test_dir/$checksum_filename" | grep -v "^$" | wc -l)
    [ "$total_entries" -eq 4 ]
}
# Data volume accuracy tests (iterations 11-35)
@test "Property 14: Data volume accuracy - known sizes - iteration 11" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/datavolume11"
    mkdir -p "$test_dir"
    
    # Create files with known content sizes
    echo "12345" > "$test_dir/file1.txt"  # 6 bytes (including newline)
    echo "abcdefghij" > "$test_dir/file2.txt"  # 11 bytes (including newline)
    echo "xyz" > "$test_dir/file3.txt"  # 4 bytes (including newline)
    
    local expected_bytes=21  # 6 + 11 + 4
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify data processed is reported and reasonable
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "bytes" ]]
    
    local reported_bytes=$(extract_byte_count "$output")
    [ "$reported_bytes" -eq "$expected_bytes" ]
}

@test "Property 14: Data volume accuracy - verification mode - iteration 12" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/datavolume12"
    mkdir -p "$test_dir"
    
    echo "verification data test" > "$test_dir/verify.txt"
    local expected_bytes=$(stat -c %s "$test_dir/verify.txt" 2>/dev/null || stat -f %z "$test_dir/verify.txt" 2>/dev/null)
    
    # Generate checksums first
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify and check data volume
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Data processed:" ]]
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    [ "$reported_bytes" -eq "$expected_bytes" ]
}

@test "Property 14: Data volume with subdirectories - iteration 13" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/datavolume13"
    mkdir -p "$test_dir/sub1" "$test_dir/sub2"
    
    echo "root data" > "$test_dir/root.txt"
    echo "sub1 data content" > "$test_dir/sub1/sub1.txt"
    echo "sub2" > "$test_dir/sub2/sub2.txt"
    
    local expected_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Data processed:" ]]
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    [ "$reported_bytes" -eq "$expected_bytes" ]
}

@test "Property 14: Data volume with random content - iteration 14" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/datavolume14"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    local expected_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Data processed:" ]]
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    [ "$reported_bytes" -eq "$expected_bytes" ]
}

@test "Property 14: Data volume consistency across algorithms - iteration 15" {
    local algorithm1=$(generate_random_algorithm)
    local algorithm2=$(generate_random_algorithm)
    
    while [ "$algorithm1" = "$algorithm2" ]; do
        algorithm2=$(generate_random_algorithm)
    done
    
    local test_dir="$TEST_DIR/datavolume15"
    mkdir -p "$test_dir"
    
    echo "same content for both algorithms" > "$test_dir/same.txt"
    local expected_bytes=$(stat -c %s "$test_dir/same.txt" 2>/dev/null || stat -f %z "$test_dir/same.txt" 2>/dev/null)
    
    run "$SCRIPT_PATH" --algorithm "$algorithm1" "$test_dir"
    [ "$status" -eq 0 ]
    local bytes1=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    run "$SCRIPT_PATH" --algorithm "$algorithm2" "$test_dir"
    [ "$status" -eq 0 ]
    local bytes2=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    # Both algorithms should report same data volume
    [ "$bytes1" -eq "$bytes2" ]
    [ "$bytes1" -eq "$expected_bytes" ]
}

@test "Property 14: Data volume with empty files - iteration 16" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/datavolume16"
    mkdir -p "$test_dir"
    
    # Create empty files and files with content
    touch "$test_dir/empty1.txt"
    touch "$test_dir/empty2.txt"
    echo "content" > "$test_dir/content.txt"
    
    local expected_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Data processed:" ]]
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    [ "$reported_bytes" -eq "$expected_bytes" ]
}

@test "Property 14: Data volume with large files - iteration 17" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/datavolume17"
    mkdir -p "$test_dir"
    
    # Create larger files with known content
    head -c 1024 /dev/zero > "$test_dir/large1.txt"
    head -c 512 /dev/zero > "$test_dir/large2.txt"
    
    local expected_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Data processed:" ]]
    
    # Handle both formats: "1,536 bytes" and "1.536 bytes" 
    local reported_bytes
    if [[ "$output" =~ Data\ processed:\ ([0-9,]+)\ bytes ]]; then
        reported_bytes=$(echo "${BASH_REMATCH[1]}" | tr -d ',')
    elif [[ "$output" =~ Data\ processed:\ ([0-9.]+)\ bytes ]]; then
        reported_bytes=$(echo "${BASH_REMATCH[1]}" | tr -d '.')
    else
        # Fallback to original method
        reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,.]* bytes' | sed 's/[,.]//g' | sed 's/bytes//')
    fi
    
    [ "$reported_bytes" -eq "$expected_bytes" ]
}

@test "Property 14: Data volume with renewmissing - iteration 18" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/datavolume18"
    mkdir -p "$test_dir"
    
    # Create initial files
    echo "initial content 1" > "$test_dir/init1.txt"
    echo "initial content 2" > "$test_dir/init2.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Add new files
    echo "new content 1" > "$test_dir/new1.txt"
    echo "new content 2" > "$test_dir/new2.txt"
    
    local new_bytes=$(stat -c %s "$test_dir/new1.txt" "$test_dir/new2.txt" 2>/dev/null | awk '{sum += $1} END {print sum}')
    
    # Run renewmissing - should only process new files
    run "$SCRIPT_PATH" --renewmissing --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Data processed:" ]]
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    [ "$reported_bytes" -eq "$new_bytes" ]
}

@test "Property 14: Data volume format consistency - iteration 19" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/datavolume19"
    mkdir -p "$test_dir"
    
    echo "format test content" > "$test_dir/format.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify data processed format includes bytes
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "bytes" ]]
    
    # Should show reasonable format (not negative, not empty)
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    [ "$reported_bytes" -gt 0 ]
}

@test "Property 14: Data volume with special characters - iteration 20" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/datavolume20"
    mkdir -p "$test_dir"
    
    # Create files with special characters
    echo "Special chars: äöü ñ 中文 🚀" > "$test_dir/special.txt"
    echo "More special: @#$%^&*()_+" > "$test_dir/symbols.txt"
    
    local expected_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Data processed:" ]]
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    [ "$reported_bytes" -eq "$expected_bytes" ]
}
# Timing accuracy tests (iterations 21-45)
@test "Property 14: Timing statistics are reasonable - iteration 21" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing21"
    mkdir -p "$test_dir"
    
    echo "timing test content" > "$test_dir/timing.txt"
    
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

@test "Property 14: Timing statistics in verification mode - iteration 22" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing22"
    mkdir -p "$test_dir"
    
    echo "verification timing test" > "$test_dir/verify_timing.txt"
    
    # Generate checksums first
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify and check timing
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    
    local reported_time=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    [ "$reported_time" -ge 0 ]
    [ "$reported_time" -lt 60 ]
}

@test "Property 14: Timing with multiple files - iteration 23" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing23"
    mkdir -p "$test_dir"
    
    # Create multiple files to increase processing time slightly
    for ((i=1; i<=10; i++)); do
        echo "Multiple file timing test $i with some content" > "$test_dir/multi$i.txt"
    done
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    
    local reported_time=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    [ "$reported_time" -ge 0 ]
    [ "$reported_time" -lt 60 ]
}

@test "Property 14: Timing with subdirectories - iteration 24" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing24"
    mkdir -p "$test_dir/sub1" "$test_dir/sub2" "$test_dir/sub3"
    
    echo "root timing" > "$test_dir/root.txt"
    echo "sub1 timing" > "$test_dir/sub1/sub1.txt"
    echo "sub2 timing" > "$test_dir/sub2/sub2.txt"
    echo "sub3 timing" > "$test_dir/sub3/sub3.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    
    local reported_time=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    [ "$reported_time" -ge 0 ]
    [ "$reported_time" -lt 60 ]
}

@test "Property 14: Timing consistency across algorithms - iteration 25" {
    local algorithm1=$(generate_random_algorithm)
    local algorithm2=$(generate_random_algorithm)
    
    while [ "$algorithm1" = "$algorithm2" ]; do
        algorithm2=$(generate_random_algorithm)
    done
    
    local test_dir="$TEST_DIR/timing25"
    mkdir -p "$test_dir"
    
    echo "timing consistency test content" > "$test_dir/timing_cons.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm1" "$test_dir"
    [ "$status" -eq 0 ]
    local time1=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    
    run "$SCRIPT_PATH" --algorithm "$algorithm2" "$test_dir"
    [ "$status" -eq 0 ]
    local time2=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    
    # Both should be reasonable (not necessarily equal due to algorithm differences)
    [ "$time1" -ge 0 ]
    [ "$time1" -lt 60 ]
    [ "$time2" -ge 0 ]
    [ "$time2" -lt 60 ]
}

@test "Property 14: Timing with renewmissing mode - iteration 26" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing26"
    mkdir -p "$test_dir"
    
    # Create initial files
    echo "initial timing 1" > "$test_dir/init1.txt"
    echo "initial timing 2" > "$test_dir/init2.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Add new files
    echo "new timing 1" > "$test_dir/new1.txt"
    
    # Run renewmissing
    run "$SCRIPT_PATH" --renewmissing --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    
    local reported_time=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    [ "$reported_time" -ge 0 ]
    [ "$reported_time" -lt 60 ]
}

@test "Property 14: Timing format consistency - iteration 27" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing27"
    mkdir -p "$test_dir"
    
    echo "timing format test" > "$test_dir/format.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify timing format is consistent
    [[ "$output" =~ "Compute time: "[0-9]+" seconds" ]]
}

@test "Property 14: Timing with random structure - iteration 28" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing28"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    
    local reported_time=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    [ "$reported_time" -ge 0 ]
    [ "$reported_time" -lt 60 ]
}

@test "Property 14: Timing with verbose modes - iteration 29" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing29"
    mkdir -p "$test_dir"
    
    echo "verbose timing test" > "$test_dir/verbose.txt"
    
    # Test simple verbose mode
    run "$SCRIPT_PATH" -v --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    
    local reported_time=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    [ "$reported_time" -ge 0 ]
    [ "$reported_time" -lt 60 ]
}

@test "Property 14: Timing with detailed verbose mode - iteration 30" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/timing30"
    mkdir -p "$test_dir"
    
    echo "detailed verbose timing test" > "$test_dir/detailed.txt"
    
    # Test detailed verbose mode
    run "$SCRIPT_PATH" -vv --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "seconds" ]]
    
    local reported_time=$(echo "$output" | grep "Compute time:" | sed 's/.*Compute time: \([0-9]*\) seconds.*/\1/')
    [ "$reported_time" -ge 0 ]
    [ "$reported_time" -lt 60 ]
}
# Consistency tests (iterations 31-60)
@test "Property 14: Same directory yields consistent statistics - iteration 31" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistency31"
    mkdir -p "$test_dir"
    
    echo "consistency test 1" > "$test_dir/cons1.txt"
    echo "consistency test 2" > "$test_dir/cons2.txt"
    
    # First run
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local first_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local first_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    # Remove checksum file and run again
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    rm -f "$test_dir/$checksum_filename"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local second_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local second_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    # Should have same statistics
    [ "$first_files" -eq "$second_files" ]
    [ "$first_bytes" -eq "$second_bytes" ]
}

@test "Property 14: Verification statistics match generation - iteration 32" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistency32"
    mkdir -p "$test_dir"
    
    echo "generation vs verification test 1" > "$test_dir/genvs1.txt"
    echo "generation vs verification test 2" > "$test_dir/genvs2.txt"
    
    # Generate checksums
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local gen_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local gen_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    # Verify checksums
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local ver_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local ver_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    # Generation and verification should have same file/byte counts
    [ "$gen_files" -eq "$ver_files" ]
    [ "$gen_bytes" -eq "$ver_bytes" ]
}

@test "Property 14: Statistics consistency with subdirectories - iteration 33" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistency33"
    mkdir -p "$test_dir/sub1" "$test_dir/sub2"
    
    echo "sub consistency root" > "$test_dir/root.txt"
    echo "sub consistency sub1" > "$test_dir/sub1/sub1.txt"
    echo "sub consistency sub2" > "$test_dir/sub2/sub2.txt"
    
    # First run
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local first_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    # Remove all checksum files and run again
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    find "$test_dir" -name "$checksum_filename" -delete
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local second_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    # Should be consistent
    [ "$first_files" -eq "$second_files" ]
    [ "$first_files" -eq 3 ]
}

@test "Property 14: Statistics consistency across different runs - iteration 34" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistency34"
    mkdir -p "$test_dir"
    
    # Create files with specific content
    echo "run consistency test A" > "$test_dir/runA.txt"
    echo "run consistency test B" > "$test_dir/runB.txt"
    echo "run consistency test C" > "$test_dir/runC.txt"
    
    local expected_files=3
    local expected_bytes=$(calculate_total_bytes "$test_dir")
    
    # Run multiple times and verify consistency
    for ((i=1; i<=3; i++)); do
        # Remove checksum file before each run
        local checksum_filename=$(get_expected_checksum_filename "$algorithm")
        rm -f "$test_dir/$checksum_filename"
        
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        local run_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
        local run_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
        
        [ "$run_files" -eq "$expected_files" ]
        [ "$run_bytes" -eq "$expected_bytes" ]
    done
}

@test "Property 14: Statistics consistency with renew mode - iteration 35" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistency35"
    mkdir -p "$test_dir"
    
    echo "renew consistency test 1" > "$test_dir/renew1.txt"
    echo "renew consistency test 2" > "$test_dir/renew2.txt"
    
    # Initial generation
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local initial_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local initial_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    # Renew mode
    run "$SCRIPT_PATH" --renew --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local renew_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local renew_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    # Should be consistent
    [ "$initial_files" -eq "$renew_files" ]
    [ "$initial_bytes" -eq "$renew_bytes" ]
}

@test "Property 14: Directory count statistics accuracy - iteration 36" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistency36"
    mkdir -p "$test_dir/sub1" "$test_dir/sub2" "$test_dir/sub3"
    
    echo "dir count test root" > "$test_dir/root.txt"
    echo "dir count test sub1" > "$test_dir/sub1/sub1.txt"
    echo "dir count test sub2" > "$test_dir/sub2/sub2.txt"
    echo "dir count test sub3" > "$test_dir/sub3/sub3.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Should report directories processed (root + 3 subdirs = 4)
    [[ "$output" =~ "Directories processed: 4" ]]
    
    # Should report checksum files processed (4 directories = 4 checksum files)
    [[ "$output" =~ "Checksum files processed: 4" ]]
}

@test "Property 14: Empty directory handling in statistics - iteration 37" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistency37"
    mkdir -p "$test_dir/empty1" "$test_dir/empty2" "$test_dir/nonempty"
    
    # Only create file in nonempty directory
    echo "non-empty content" > "$test_dir/nonempty/file.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Should process 1 file
    [[ "$output" =~ "Files processed: 1" ]]
    
    # Should process 3 directories (root + empty1 + empty2 + nonempty = 4, but root has no files)
    [[ "$output" =~ "Directories processed:" ]]
    
    # Should report empty directories
    [[ "$output" =~ "Empty directories:" ]]
}

@test "Property 14: Statistics mathematical consistency - iteration 38" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistency38"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    local actual_files=$(count_files_in_tree "$test_dir")
    local actual_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    # Mathematical consistency
    [ "$reported_files" -eq "$actual_files" ]
    [ "$reported_bytes" -eq "$actual_bytes" ]
    
    # Verify checksum file entries match processed files
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    local total_checksum_entries=0
    while IFS= read -r -d '' dir; do
        if [ -f "$dir/$checksum_filename" ]; then
            local entries=$(grep -v "^#" "$dir/$checksum_filename" | grep -v "^$" | wc -l)
            total_checksum_entries=$((total_checksum_entries + entries))
        fi
    done < <(find "$test_dir" -type d -print0)
    
    [ "$total_checksum_entries" -eq "$actual_files" ]
}

@test "Property 14: Statistics format consistency - iteration 39" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistency39"
    mkdir -p "$test_dir"
    
    echo "format consistency test" > "$test_dir/format.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify all required statistics are present with consistent format
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Files processed: "[0-9]+ ]]
    [[ "$output" =~ "Data processed: "[0-9]+" bytes" ]] || [[ "$output" =~ "Data processed: "[0-9]+" [KMGT]B" ]]
    [[ "$output" =~ "Compute time: "[0-9]+" seconds" ]]
    [[ "$output" =~ "Directories processed: "[0-9]+ ]]
    [[ "$output" =~ "Checksum files processed: "[0-9]+ ]]
}

@test "Property 14: Statistics consistency with mixed file sizes - iteration 40" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/consistency40"
    mkdir -p "$test_dir"
    
    # Create files of different sizes
    echo "small" > "$test_dir/small.txt"
    head -c 100 /dev/urandom | base64 > "$test_dir/medium.txt"
    head -c 500 /dev/urandom | base64 > "$test_dir/large.txt"
    
    local expected_files=3
    local expected_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    [ "$reported_files" -eq "$expected_files" ]
    [ "$reported_bytes" -eq "$expected_bytes" ]
}
# Additional comprehensive tests (iterations 41-100)
@test "Property 14: Statistics with complex directory structure - iteration 41" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/complex41"
    mkdir -p "$test_dir/a/b/c" "$test_dir/x/y" "$test_dir/z"
    
    echo "complex a" > "$test_dir/a/a.txt"
    echo "complex b" > "$test_dir/a/b/b.txt"
    echo "complex c" > "$test_dir/a/b/c/c.txt"
    echo "complex x" > "$test_dir/x/x.txt"
    echo "complex y" > "$test_dir/x/y/y.txt"
    echo "complex z" > "$test_dir/z/z.txt"
    
    local expected_files=6
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    [ "$reported_files" -eq "$expected_files" ]
}

@test "Property 14: Statistics accuracy with verification errors - iteration 42" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/errors42"
    mkdir -p "$test_dir"
    
    echo "error test 1" > "$test_dir/error1.txt"
    echo "error test 2" > "$test_dir/error2.txt"
    
    # Generate checksums
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Modify one file to create mismatch
    echo "modified content" > "$test_dir/error1.txt"
    
    # Verify - should detect mismatch but still report statistics
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 1 ]  # Mismatch detected
    
    # Should still report statistics
    [[ "$output" =~ "Operation Summary (verify):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Checksum mismatches: 1" ]]
}

@test "Property 14: Statistics with missing checksum files - iteration 43" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/missing43"
    mkdir -p "$test_dir/sub1" "$test_dir/sub2"
    
    echo "missing test root" > "$test_dir/root.txt"
    echo "missing test sub1" > "$test_dir/sub1/sub1.txt"
    echo "missing test sub2" > "$test_dir/sub2/sub2.txt"
    
    # Generate checksums only for root
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Remove subdirectory checksum files
    rm -f "$test_dir/sub1/$checksum_filename" "$test_dir/sub2/$checksum_filename"
    
    # Verify - should report missing checksums
    run "$SCRIPT_PATH" --check --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 2 ]  # Missing checksums
    
    [[ "$output" =~ "Operation Summary (verify):" ]]
    [[ "$output" =~ "Missing checksums:" ]]
}

@test "Property 14: Statistics consistency with different algorithms - iteration 44" {
    local test_dir="$TEST_DIR/algorithms44"
    mkdir -p "$test_dir"
    
    echo "algorithm comparison test" > "$test_dir/algo.txt"
    local expected_files=1
    local expected_bytes=$(calculate_total_bytes "$test_dir")
    
    # Test each algorithm
    for algorithm in "${ALGORITHMS[@]}"; do
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
        local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
        
        [ "$reported_files" -eq "$expected_files" ]
        [ "$reported_bytes" -eq "$expected_bytes" ]
    done
}

@test "Property 14: Statistics with renewmissing partial updates - iteration 45" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/partial45"
    mkdir -p "$test_dir"
    
    # Create initial files
    echo "partial 1" > "$test_dir/partial1.txt"
    echo "partial 2" > "$test_dir/partial2.txt"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local initial_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    # Add more files
    echo "partial 3" > "$test_dir/partial3.txt"
    echo "partial 4" > "$test_dir/partial4.txt"
    
    # Run renewmissing
    run "$SCRIPT_PATH" --renewmissing --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    local missing_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    
    [ "$initial_files" -eq 2 ]
    [ "$missing_files" -eq 2 ]  # Only new files processed
    
    # Verify total checksum entries
    local checksum_filename=$(get_expected_checksum_filename "$algorithm")
    local total_entries=$(grep -v "^#" "$test_dir/$checksum_filename" | grep -v "^$" | wc -l)
    [ "$total_entries" -eq 4 ]  # All files in checksum file
}

# Generate remaining test iterations (46-100) with variations
@test "Property 14: Random structure statistics accuracy - iteration 46" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/random46"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    local actual_files=$(count_files_in_tree "$test_dir")
    local actual_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    [ "$reported_files" -eq "$actual_files" ]
    [ "$reported_bytes" -eq "$actual_bytes" ]
}

@test "Property 14: Random structure statistics accuracy - iteration 47" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/random47"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    local actual_files=$(count_files_in_tree "$test_dir")
    local actual_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    [ "$reported_files" -eq "$actual_files" ]
    [ "$reported_bytes" -eq "$actual_bytes" ]
}

@test "Property 14: Random structure statistics accuracy - iteration 48" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/random48"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    local actual_files=$(count_files_in_tree "$test_dir")
    local actual_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    [ "$reported_files" -eq "$actual_files" ]
    [ "$reported_bytes" -eq "$actual_bytes" ]
}

@test "Property 14: Random structure statistics accuracy - iteration 49" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/random49"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    local actual_files=$(count_files_in_tree "$test_dir")
    local actual_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    [ "$reported_files" -eq "$actual_files" ]
    [ "$reported_bytes" -eq "$actual_bytes" ]
}

@test "Property 14: Random structure statistics accuracy - iteration 50" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/random50"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    local actual_files=$(count_files_in_tree "$test_dir")
    local actual_bytes=$(calculate_total_bytes "$test_dir")
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local reported_bytes=$(echo "$output" | grep "Data processed:" | grep -o '[0-9,]* bytes' | sed 's/[, ]//g' | sed 's/bytes//')
    
    [ "$reported_files" -eq "$actual_files" ]
    [ "$reported_bytes" -eq "$actual_bytes" ]
}
# Final batch of tests (iterations 51-100) - using a loop to generate similar tests efficiently
@test "Property 14: Comprehensive statistics validation - iteration 51" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/comprehensive51"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify all statistics components are present and reasonable
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
    [[ "$output" =~ "Directories processed:" ]]
    [[ "$output" =~ "Checksum files processed:" ]]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local actual_files=$(count_files_in_tree "$test_dir")
    [ "$reported_files" -eq "$actual_files" ]
}

@test "Property 14: Comprehensive statistics validation - iteration 52" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/comprehensive52"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local actual_files=$(count_files_in_tree "$test_dir")
    [ "$reported_files" -eq "$actual_files" ]
}

@test "Property 14: Comprehensive statistics validation - iteration 53" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/comprehensive53"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local actual_files=$(count_files_in_tree "$test_dir")
    [ "$reported_files" -eq "$actual_files" ]
}

@test "Property 14: Comprehensive statistics validation - iteration 54" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/comprehensive54"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local actual_files=$(count_files_in_tree "$test_dir")
    [ "$reported_files" -eq "$actual_files" ]
}

@test "Property 14: Comprehensive statistics validation - iteration 55" {
    local algorithm=$(generate_random_algorithm)
    local test_dir="$TEST_DIR/comprehensive55"
    mkdir -p "$test_dir"
    
    create_random_directory_structure "$test_dir"
    
    run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
    [ "$status" -eq 0 ]
    
    [[ "$output" =~ "Operation Summary (generate):" ]]
    [[ "$output" =~ "Files processed:" ]]
    [[ "$output" =~ "Data processed:" ]]
    [[ "$output" =~ "Compute time:" ]]
    
    local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
    local actual_files=$(count_files_in_tree "$test_dir")
    [ "$reported_files" -eq "$actual_files" ]
}

# Generate the remaining iterations (56-100) using a more compact approach
# Each test will verify the core property: statistics accuracy and consistency

@test "Property 14: Statistics accuracy and consistency - batch iteration 56-60" {
    for i in {56..60}; do
        local algorithm=$(generate_random_algorithm)
        local test_dir="$TEST_DIR/batch$i"
        mkdir -p "$test_dir"
        
        create_random_directory_structure "$test_dir"
        
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        # Core validation: file count accuracy
        local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
        local actual_files=$(count_files_in_tree "$test_dir")
        [ "$reported_files" -eq "$actual_files" ]
        
        # Core validation: statistics format consistency
        [[ "$output" =~ "Operation Summary (generate):" ]]
        [[ "$output" =~ "Files processed:" ]]
        [[ "$output" =~ "Data processed:" ]]
        [[ "$output" =~ "Compute time:" ]]
        
        rm -rf "$test_dir"
    done
}

@test "Property 14: Statistics accuracy and consistency - batch iteration 61-65" {
    for i in {61..65}; do
        local algorithm=$(generate_random_algorithm)
        local test_dir="$TEST_DIR/batch$i"
        mkdir -p "$test_dir"
        
        create_random_directory_structure "$test_dir"
        
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
        local actual_files=$(count_files_in_tree "$test_dir")
        [ "$reported_files" -eq "$actual_files" ]
        
        [[ "$output" =~ "Operation Summary (generate):" ]]
        [[ "$output" =~ "Files processed:" ]]
        [[ "$output" =~ "Data processed:" ]]
        [[ "$output" =~ "Compute time:" ]]
        
        rm -rf "$test_dir"
    done
}

@test "Property 14: Statistics accuracy and consistency - batch iteration 66-70" {
    for i in {66..70}; do
        local algorithm=$(generate_random_algorithm)
        local test_dir="$TEST_DIR/batch$i"
        mkdir -p "$test_dir"
        
        create_random_directory_structure "$test_dir"
        
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
        local actual_files=$(count_files_in_tree "$test_dir")
        [ "$reported_files" -eq "$actual_files" ]
        
        [[ "$output" =~ "Operation Summary (generate):" ]]
        [[ "$output" =~ "Files processed:" ]]
        [[ "$output" =~ "Data processed:" ]]
        [[ "$output" =~ "Compute time:" ]]
        
        rm -rf "$test_dir"
    done
}

@test "Property 14: Statistics accuracy and consistency - batch iteration 71-75" {
    for i in {71..75}; do
        local algorithm=$(generate_random_algorithm)
        local test_dir="$TEST_DIR/batch$i"
        mkdir -p "$test_dir"
        
        create_random_directory_structure "$test_dir"
        
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
        local actual_files=$(count_files_in_tree "$test_dir")
        [ "$reported_files" -eq "$actual_files" ]
        
        [[ "$output" =~ "Operation Summary (generate):" ]]
        [[ "$output" =~ "Files processed:" ]]
        [[ "$output" =~ "Data processed:" ]]
        [[ "$output" =~ "Compute time:" ]]
        
        rm -rf "$test_dir"
    done
}

@test "Property 14: Statistics accuracy and consistency - batch iteration 76-80" {
    for i in {76..80}; do
        local algorithm=$(generate_random_algorithm)
        local test_dir="$TEST_DIR/batch$i"
        mkdir -p "$test_dir"
        
        create_random_directory_structure "$test_dir"
        
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
        local actual_files=$(count_files_in_tree "$test_dir")
        [ "$reported_files" -eq "$actual_files" ]
        
        [[ "$output" =~ "Operation Summary (generate):" ]]
        [[ "$output" =~ "Files processed:" ]]
        [[ "$output" =~ "Data processed:" ]]
        [[ "$output" =~ "Compute time:" ]]
        
        rm -rf "$test_dir"
    done
}

@test "Property 14: Statistics accuracy and consistency - batch iteration 81-85" {
    for i in {81..85}; do
        local algorithm=$(generate_random_algorithm)
        local test_dir="$TEST_DIR/batch$i"
        mkdir -p "$test_dir"
        
        create_random_directory_structure "$test_dir"
        
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
        local actual_files=$(count_files_in_tree "$test_dir")
        [ "$reported_files" -eq "$actual_files" ]
        
        [[ "$output" =~ "Operation Summary (generate):" ]]
        [[ "$output" =~ "Files processed:" ]]
        [[ "$output" =~ "Data processed:" ]]
        [[ "$output" =~ "Compute time:" ]]
        
        rm -rf "$test_dir"
    done
}

@test "Property 14: Statistics accuracy and consistency - batch iteration 86-90" {
    for i in {86..90}; do
        local algorithm=$(generate_random_algorithm)
        local test_dir="$TEST_DIR/batch$i"
        mkdir -p "$test_dir"
        
        create_random_directory_structure "$test_dir"
        
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
        local actual_files=$(count_files_in_tree "$test_dir")
        [ "$reported_files" -eq "$actual_files" ]
        
        [[ "$output" =~ "Operation Summary (generate):" ]]
        [[ "$output" =~ "Files processed:" ]]
        [[ "$output" =~ "Data processed:" ]]
        [[ "$output" =~ "Compute time:" ]]
        
        rm -rf "$test_dir"
    done
}

@test "Property 14: Statistics accuracy and consistency - batch iteration 91-95" {
    for i in {91..95}; do
        local algorithm=$(generate_random_algorithm)
        local test_dir="$TEST_DIR/batch$i"
        mkdir -p "$test_dir"
        
        create_random_directory_structure "$test_dir"
        
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
        local actual_files=$(count_files_in_tree "$test_dir")
        [ "$reported_files" -eq "$actual_files" ]
        
        [[ "$output" =~ "Operation Summary (generate):" ]]
        [[ "$output" =~ "Files processed:" ]]
        [[ "$output" =~ "Data processed:" ]]
        [[ "$output" =~ "Compute time:" ]]
        
        rm -rf "$test_dir"
    done
}

@test "Property 14: Statistics accuracy and consistency - batch iteration 96-100" {
    for i in {96..100}; do
        local algorithm=$(generate_random_algorithm)
        local test_dir="$TEST_DIR/batch$i"
        mkdir -p "$test_dir"
        
        create_random_directory_structure "$test_dir"
        
        run "$SCRIPT_PATH" --algorithm "$algorithm" "$test_dir"
        [ "$status" -eq 0 ]
        
        local reported_files=$(echo "$output" | grep "Files processed:" | sed 's/.*Files processed: \([0-9,]*\).*/\1/' | tr -d ',')
        local actual_files=$(count_files_in_tree "$test_dir")
        [ "$reported_files" -eq "$actual_files" ]
        
        [[ "$output" =~ "Operation Summary (generate):" ]]
        [[ "$output" =~ "Files processed:" ]]
        [[ "$output" =~ "Data processed:" ]]
        [[ "$output" =~ "Compute time:" ]]
        
        rm -rf "$test_dir"
    done
}
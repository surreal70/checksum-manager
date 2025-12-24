#!/usr/bin/env bats

# Property-based tests for header management and version tracking functionality
# Feature: directory-checksum-manager, Property 15: Header Management and Version Tracking

setup() {
    # Create test directory structure
    export TEST_DIR="/data/testdir/header_test_$_$(date +%s)"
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

# Helper function to extract header section from script
extract_header_section() {
    local script_path=$1
    # Extract lines from after shebang until first non-comment line
    sed -n '2,/^[^#]/p' "$script_path" | sed '$d'
}

# Helper function to check if line is a comment
is_comment_line() {
    local line=$1
    [[ "$line" =~ ^#.* ]] || [[ "$line" =~ ^[[:space:]]*$ ]]
}

# Property 15: Header Management and Version Tracking
# For any script modification or version update, the header management system should maintain 
# accurate author information, copyright notices, version numbers, and changelog entries 
# while preserving the shebang line and script functionality.
# **Validates: Requirements 10.1, 10.2, 10.3, 10.4, 10.5**

@test "Property 15: Shebang line preservation - iteration 1" {
    # Verify the script starts with proper shebang
    local first_line=$(head -1 "$SCRIPT_PATH")
    [[ "$first_line" == "#!/bin/bash" ]]
    
    # Verify script is executable and functional
    run "$SCRIPT_PATH" --help
    [ "$status" -eq 0 ]
    [[ "$output" =~ "Directory Checksum Manager" ]]
}

@test "Property 15: Author information presence - iteration 2" {
    # Extract header section
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    
    # Verify author information is present
    [[ "$header_content" =~ "Engineered by Andreas Huemmer" ]]
    [[ "$header_content" =~ "andreas.huemmer@adminsend.de" ]]
    
    # Verify it's in comment format (hash syntax)
    local author_line=$(echo "$header_content" | grep "Engineered by Andreas Huemmer")
    [[ "$author_line" =~ ^#.* ]]
}

@test "Property 15: Copyright notice with current year - iteration 3" {
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    local current_year=$(date +%Y)
    
    # Verify copyright notice is present
    [[ "$header_content" =~ "Copyright" ]]
    [[ "$header_content" =~ "$current_year" ]]
    [[ "$header_content" =~ "Andreas Huemmer" ]]
    
    # Verify it's in comment format
    local copyright_line=$(echo "$header_content" | grep "Copyright")
    [[ "$copyright_line" =~ ^#.* ]]
}

@test "Property 15: MIT license reference - iteration 4" {
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    
    # Verify MIT license reference is present
    [[ "$header_content" =~ "MIT License" ]] || [[ "$header_content" =~ "Licensed under the MIT" ]]
    
    # Verify it's in comment format
    local license_line=$(echo "$header_content" | grep -i "mit")
    [[ "$license_line" =~ ^#.* ]]
}

@test "Property 15: Version information presence - iteration 5" {
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    
    # Verify version information is present
    [[ "$header_content" =~ "Version:" ]]
    
    # Verify version follows semantic versioning pattern (X.Y.Z)
    local version_line=$(echo "$header_content" | grep "Version:")
    [[ "$version_line" =~ [0-9]+\.[0-9]+\.[0-9]+ ]]
    
    # Verify it's in comment format
    [[ "$version_line" =~ ^#.* ]]
}

@test "Property 15: Changelog entries presence - iteration 6" {
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    
    # Verify changelog section is present
    [[ "$header_content" =~ "Changelog:" ]]
    
    # Verify at least one changelog entry exists
    local changelog_entries=$(echo "$header_content" | grep -A 10 "Changelog:" | grep -E "^#.*[0-9]+\.[0-9]+\.[0-9]+.*-")
    [ -n "$changelog_entries" ]
    
    # Verify changelog entries are in comment format
    while IFS= read -r line; do
        if [[ -n "$line" ]]; then
            [[ "$line" =~ ^#.* ]]
        fi
    done <<< "$changelog_entries"
}

@test "Property 15: Hash comment syntax consistency - iteration 7" {
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    
    # Verify all header lines use hash comment syntax or are empty
    while IFS= read -r line; do
        if [[ -n "$line" && ! "$line" =~ ^[[:space:]]*$ ]]; then
            [[ "$line" =~ ^#.* ]]
        fi
    done <<< "$header_content"
}

@test "Property 15: Header completeness and structure - iteration 8" {
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    
    # Verify all required header components are present
    [[ "$header_content" =~ "Directory Checksum Manager" ]]
    [[ "$header_content" =~ "Engineered by Andreas Huemmer" ]]
    [[ "$header_content" =~ "Copyright" ]]
    [[ "$header_content" =~ "MIT" ]]
    [[ "$header_content" =~ "Version:" ]]
    [[ "$header_content" =~ "Changelog:" ]]
    [[ "$header_content" =~ "Description:" ]]
    
    # Verify header doesn't interfere with script functionality
    run "$SCRIPT_PATH" --help
    [ "$status" -eq 0 ]
}

@test "Property 15: Script functionality preservation - iteration 9" {
    local test_dir="$TEST_DIR/functionality_test"
    mkdir -p "$test_dir"
    echo "test content" > "$test_dir/test.txt"
    
    # Verify script works correctly despite header presence
    run "$SCRIPT_PATH" --algorithm sha256 "$test_dir"
    [ "$status" -eq 0 ]
    
    # Verify checksum file was created
    [ -f "$test_dir/checksums.sha256" ]
    
    # Verify checksum file contains expected content
    grep -q "test.txt" "$test_dir/checksums.sha256"
}

@test "Property 15: Header format consistency across script modifications - iteration 10" {
    # This test verifies that the header format is consistent and well-structured
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    
    # Count the number of header sections
    local title_count=$(echo "$header_content" | grep -c "Directory Checksum Manager" || echo "0")
    local author_count=$(echo "$header_content" | grep -c "Engineered by Andreas Huemmer" || echo "0")
    local copyright_count=$(echo "$header_content" | grep -c "Copyright" || echo "0")
    local version_count=$(echo "$header_content" | grep -c "Version:" || echo "0")
    local changelog_count=$(echo "$header_content" | grep -c "Changelog:" || echo "0")
    
    # Each section should appear exactly once
    [ "$title_count" -eq 1 ]
    [ "$author_count" -eq 1 ]
    [ "$copyright_count" -eq 1 ]
    [ "$version_count" -eq 1 ]
    [ "$changelog_count" -eq 1 ]
    
    # Verify header is properly separated from code
    local first_code_line=$(grep -n "^[^#]" "$SCRIPT_PATH" | head -1 | cut -d: -f1)
    [ "$first_code_line" -gt 2 ]  # Should be after shebang and header
}

@test "Property 15: Email format validation - iteration 11" {
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    
    # Verify email format is correct
    [[ "$header_content" =~ \[andreas\.huemmer@adminsend\.de\] ]]
    
    # Verify email is within square brackets as specified
    local author_line=$(echo "$header_content" | grep "Engineered by Andreas Huemmer")
    [[ "$author_line" =~ \[.*@.*\] ]]
}

@test "Property 15: Version format validation - iteration 12" {
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    local version_line=$(echo "$header_content" | grep "Version:")
    
    # Extract version number
    local version=$(echo "$version_line" | sed 's/.*Version: *\([0-9]*\.[0-9]*\.[0-9]*\).*/\1/')
    
    # Verify semantic versioning format (major.minor.patch)
    [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
    
    # Verify version is not empty
    [ -n "$version" ]
    [ "$version" != "Version:" ]
}

@test "Property 15: Description field presence and accuracy - iteration 13" {
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    
    # Verify description is present
    [[ "$header_content" =~ "Description:" ]]
    
    # Verify description mentions key functionality
    [[ "$header_content" =~ "checksum" ]]
    [[ "$header_content" =~ "directory" ]]
    [[ "$header_content" =~ "hash algorithms" ]] || [[ "$header_content" =~ "algorithms" ]]
    
    # Verify description is in comment format
    local description_line=$(echo "$header_content" | grep "Description:")
    [[ "$description_line" =~ ^#.* ]]
}

@test "Property 15: Header placement after shebang - iteration 14" {
    # Verify shebang is first line
    local line1=$(sed -n '1p' "$SCRIPT_PATH")
    [[ "$line1" == "#!/bin/bash" ]]
    
    # Verify header starts immediately after shebang
    local line2=$(sed -n '2p' "$SCRIPT_PATH")
    [[ "$line2" =~ ^#.* ]] || [[ "$line2" =~ ^[[:space:]]*$ ]]
    
    # Verify header contains expected content within first 20 lines
    local first_20_lines=$(head -20 "$SCRIPT_PATH")
    [[ "$first_20_lines" =~ "Directory Checksum Manager" ]]
    [[ "$first_20_lines" =~ "Engineered by Andreas Huemmer" ]]
}

@test "Property 15: Changelog format validation - iteration 15" {
    local header_content=$(extract_header_section "$SCRIPT_PATH")
    
    # Extract changelog section
    local changelog_section=$(echo "$header_content" | sed -n '/Changelog:/,$p')
    
    # Verify changelog entries follow version - description format
    local changelog_entries=$(echo "$changelog_section" | grep -E "^#.*[0-9]+\.[0-9]+\.[0-9]+.*-")
    [ -n "$changelog_entries" ]
    
    # Verify at least one entry mentions "Initial release" or similar
    [[ "$changelog_section" =~ "Initial release" ]] || [[ "$changelog_section" =~ "initial" ]] || [[ "$changelog_section" =~ "release" ]]
    
    # Verify changelog entries are properly formatted
    while IFS= read -r entry; do
        if [[ -n "$entry" ]]; then
            # Should be: # version - description
            [[ "$entry" =~ ^#.*[0-9]+\.[0-9]+\.[0-9]+.*-.* ]]
        fi
    done <<< "$changelog_entries"
}
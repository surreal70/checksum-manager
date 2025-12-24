# Design Document: Directory Checksum Manager

## Overview

The Directory Checksum Manager is a POSIX-compatible shell script that provides comprehensive checksum management for directory trees using multiple hash algorithms (MD5, SHA1, SHA256, CRC32). The system creates algorithm-specific checksum files in each directory containing hashes for local files, supports verification of file integrity, and handles cross-platform differences between Linux and macOS checksum utilities.

The design emphasizes portability, robust error handling, and clear user feedback while maintaining simplicity and efficiency for large directory structures.

## Architecture

The application follows a modular shell script architecture with clear separation of concerns:

```
checksum-manager.sh
├── Command Line Parsing
├── Algorithm Selection & Validation
├── Platform Detection & Tool Selection  
├── Directory Traversal Engine
├── Checksum Generation Module
├── Checksum Verification Module
├── Statistics Collection Module
├── Exit Code Management
├── Header Management Module
├── Shell Framework Compliance
└── Error Handling & Logging
```

### Core Components

1. **Main Controller**: Orchestrates the overall workflow based on command-line arguments
2. **Algorithm Selector**: Validates and configures the selected hash algorithm
3. **Platform Adapter**: Detects the operating system and selects appropriate checksum commands for each algorithm
4. **Directory Walker**: Recursively traverses directory structures
5. **Checksum Engine**: Handles generation and verification of hashes using the selected algorithm
6. **File Manager**: Manages algorithm-specific checksum file creation, reading, and validation
7. **Statistics Collector**: Tracks processing metrics including file counts, data volumes, and timing
8. **Exit Code Manager**: Determines and sets appropriate exit codes based on operation results
9. **Header Manager**: Manages author, copyright, and version information in the script file
10. **Shell Framework Enforcer**: Ensures compliance with Unix shell scripting best practices
11. **Reporter**: Provides consistent output formatting and progress reporting

## Components and Interfaces

### Algorithm Selection Module

**Purpose**: Validate and configure the selected hash algorithm with appropriate commands and file extensions.

**Interface**:
```bash
validate_algorithm(algorithm)
# Parameters: algorithm (string: md5|sha1|sha256|crc)
# Returns: 0 if valid, 1 if invalid

get_checksum_filename(algorithm)
# Parameters: algorithm (string)
# Returns: Filename string (e.g., "checksums.md5", "checksums.sha256")

get_algorithm_commands(algorithm, platform)
# Parameters: algorithm (string), platform (string)
# Returns: Sets global variables for generation and verification commands
```

**Supported Algorithms**:
- **MD5**: Fast but cryptographically broken, suitable for file integrity checks
- **SHA1**: Faster than SHA256 but deprecated for security applications
- **SHA256**: Cryptographically secure, recommended for security-sensitive applications
- **CRC32**: Fastest, suitable for basic corruption detection

**Algorithm-to-Command Mapping**:
```bash
# Linux
MD5: md5sum
SHA1: sha1sum  
SHA256: sha256sum
CRC32: cksum

# macOS
MD5: md5
SHA1: shasum -a 1
SHA256: shasum -a 256
CRC32: cksum
```

### Platform Detection Module

**Purpose**: Automatically detect the operating system and configure appropriate checksum commands for each algorithm.

**Interface**:
```bash
detect_platform()
# Returns: Sets global variables for platform type

get_checksum_command(algorithm)
# Parameters: algorithm (string)
# Returns: Command string for generating checksums with specified algorithm

get_verify_command(algorithm) 
# Parameters: algorithm (string)
# Returns: Command string for verifying checksums with specified algorithm

validate_algorithm_support(algorithm)
# Parameters: algorithm (string)
# Returns: 0 if algorithm is supported on current platform, 1 if not
```

**Implementation Strategy**:
- Use `uname -s` to detect operating system
- For each algorithm, map to appropriate platform-specific command
- Validate command availability before proceeding
- Exit with error if selected algorithm is not supported on current platform

### Directory Traversal Engine

**Purpose**: Recursively walk directory trees and identify files for checksum operations.

**Interface**:
```bash
process_directory(directory_path, operation_mode)
# Parameters: directory_path (string), operation_mode (generate|verify)
# Returns: Exit code (0=success, 1=error)

should_skip_file(file_path)
# Parameters: file_path (string)
# Returns: 0 if file should be processed, 1 if skipped
```

**Behavior**:
- Process directories in depth-first order
- Skip symbolic links by default (configurable)
- Handle permission errors gracefully
- Create checksum files in each directory for local files only
- Skip existing checksum files during traversal

### Statistics Collection Module

**Purpose**: Track and report comprehensive processing metrics for both generation and verification operations.

**Interface**:
```bash
init_statistics()
# Initializes statistics tracking variables

record_file_processed(file_path, file_size)
# Parameters: file_path (string), file_size (bytes)
# Records processing of a single file

record_missing_checksum(path, type)
# Parameters: path (string), type (file|directory)
# Records missing checksum file during verification

start_timer()
# Starts timing measurement

stop_timer()
# Stops timing measurement and calculates duration

display_statistics(operation_type)
# Parameters: operation_type (generate|verify)
# Displays formatted statistics summary
```

**Tracked Metrics**:
- **File Count**: Total number of files processed
- **Data Volume**: Total bytes processed (sum of all file sizes)
- **Compute Time**: Total elapsed time for the operation
- **Missing Checksums**: Count of files/directories with missing checksum files (verification only)

**Statistics Display Format**:
```
Operation Summary:
  Files processed: 1,234
  Data processed: 45.6 MB (47,829,504 bytes)
  Compute time: 2.34 seconds
  Missing checksums: 5 files, 2 directories (verification only)
```

### Exit Code Management Module

**Purpose**: Determine and set appropriate exit codes based on operation results to support batch operations and automation.

**Interface**:
```bash
set_exit_code(code, reason)
# Parameters: code (integer), reason (string)
# Sets the exit code and logs the reason

get_final_exit_code()
# Returns: The appropriate exit code based on accumulated errors and results

exit_with_code(code, message)
# Parameters: code (integer), message (string)
# Displays message and exits with specified code
```

**Exit Code Definitions**:
- **0**: Complete success - all operations completed without errors
- **1**: Checksum mismatches detected during verification
- **2**: Missing checksum files during verification
- **3**: Invalid command-line arguments provided
- **4**: Unsupported algorithm specified
- **5**: Required system commands missing
- **6**: File system errors (permission denied, disk full, I/O errors)
- **7**: Target directory does not exist or is inaccessible
- **8**: Partial success - some operations completed with recoverable errors

**Exit Code Priority Logic**:
When multiple error conditions occur, the exit code follows this priority order:
1. Fatal errors (codes 3-7) take precedence over operational errors
2. Among operational errors, verification failures (codes 1-2) take precedence
3. Partial success (code 8) is used when some operations succeed despite recoverable errors

**Batch Operation Support**:
- Clear distinction between different failure types for automated processing
- Consistent exit codes across all operation modes
- Documentation of exit codes in help output for script integration

### Header Management Module

**Purpose**: Manage author, copyright, version, and changelog information in the shell script file.

**Interface**:
```bash
add_header_block()
# Adds standardized header with author and copyright information

update_version_info(change_description)
# Parameters: change_description (string)
# Updates version number and adds changelog entry

validate_header_format()
# Validates existing header format and completeness
```

**Header Format**:
```bash
#!/bin/bash
#
# Directory Checksum Manager
# Engineered by Andreas Huemmer [andreas.huemmer@adminsend.de]
# 
# Copyright (c) 2024 Andreas Huemmer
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
```

### Shell Framework Compliance Module

**Purpose**: Ensure the script follows Unix shell scripting best practices for security, portability, and maintainability.

**Interface**:
```bash
enforce_shell_options()
# Sets proper shell options: set -euo pipefail

validate_variable_quoting()
# Checks all variable usage for proper quoting

validate_input_parameters()
# Validates all user input and command-line parameters

check_posix_compliance()
# Validates POSIX compatibility where required
```

**Framework Standards**:
- **Error Handling**: Automatic script termination on errors (set -e)
- **Undefined Variables**: Error on undefined variable usage (set -u)
- **Pipe Failures**: Detect and handle pipe failures (set -o pipefail)
- **Variable Quoting**: All variables properly quoted to handle spaces and special characters
- **Input Validation**: All user input validated before use
- **Function Documentation**: All functions documented with parameters and return values
- **Structured Code**: Clear organization with header comments and logical sections

### Checksum Generation Module

**Purpose**: Generate checksums using the selected algorithm and create algorithm-specific checksum files with support for selective regeneration.

**Interface**:
```bash
generate_checksums(directory_path, algorithm, mode)
# Parameters: directory_path (string), algorithm (string), mode (full|renew|renewmissing)
# Returns: Exit code and creates algorithm-specific checksum file

calculate_file_hash(file_path, algorithm)
# Parameters: file_path (string), algorithm (string)
# Returns: Hash string using specified algorithm

identify_missing_checksums(directory_path, algorithm)
# Parameters: directory_path (string), algorithm (string)
# Returns: List of files missing from existing checksum file

merge_checksums(existing_checksums, new_checksums)
# Parameters: existing_checksums (array), new_checksums (array)
# Returns: Merged checksum data preserving existing entries
```

**Generation Modes**:
- **Full**: Generate checksums for all files (default behavior)
- **Renew**: Recalculate all checksums, overwriting existing checksum files
- **RenewMissing**: Calculate checksums only for files missing from existing checksum files, preserve existing entries

**RenewMissing Logic**:
1. Read existing checksum file if present
2. Compare file list in directory with entries in checksum file
3. Calculate checksums only for files not present in checksum file
4. Merge new checksums with existing ones
5. Write updated checksum file preserving existing entries

**Checksum File Format**:
```
<hash>  <filename>
<hash>  <filename>
...
```

**File Naming Convention**: 
- MD5: `checksums.md5`
- SHA1: `checksums.sha1` 
- SHA256: `checksums.sha256`
- CRC32: `checksums.crc`

### Checksum Verification Module

**Purpose**: Verify file integrity against existing algorithm-specific checksum files with comprehensive statistics tracking.

**Interface**:
```bash
verify_checksums(directory_path, algorithm)
# Parameters: directory_path (string), algorithm (string)
# Returns: Exit code (0=all valid, 1=mismatches found, 2=missing checksums)

verify_single_file(file_path, expected_hash, algorithm)
# Parameters: file_path (string), expected_hash (string), algorithm (string)
# Returns: 0 if match, 1 if mismatch

count_missing_checksums(directory_path, algorithm)
# Parameters: directory_path (string), algorithm (string)
# Returns: Count of directories without checksum files
```

**Verification Logic**:
- Read algorithm-specific checksum file in each directory
- Calculate current hash for each listed file using the same algorithm
- Compare against stored hash and track statistics
- Report mismatches and missing files
- Count and report directories with missing checksum files
- Track all processing metrics for final statistics display

### Command Line Interface

**Usage Pattern**:
```bash
checksum-manager.sh [OPTIONS] DIRECTORY

Options:
  --algorithm ALGO    Use specified hash algorithm (md5|sha1|sha256|crc, default: sha256)
  --check             Verify files against existing checksums
  --renew             Force regeneration of existing checksums  
  --renewmissing      Calculate only missing checksums, preserve existing ones
  -v                  Display simple verbose output (processed files and checksums)
  -vv                 Display detailed verbose output (comprehensive processing information)
  --help              Show usage information
```

**Argument Processing**:
- Validate directory path exists and is readable
- Validate algorithm selection and system support
- Ensure mutually exclusive options (--check, --renew, and --renewmissing cannot be combined)
- Default to SHA256 when no algorithm specified
- Provide clear error messages for invalid usage

## Data Models

### Checksum File Structure

Each directory contains an algorithm-specific checksum file with the following format:

```
# Generated by Directory Checksum Manager
# Algorithm: SHA256
# Date: YYYY-MM-DD HH:MM:SS
<hash>  <filename>
<hash>  <filename>
```

**File Naming by Algorithm**:
- MD5: `checksums.md5`
- SHA1: `checksums.sha1`
- SHA256: `checksums.sha256` 
- CRC32: `checksums.crc`

**Constraints**:
- One checksum file per algorithm per directory
- Contains only files from the same directory (no subdirectory files)
- Uses two spaces between hash and filename for compatibility
- Includes metadata header with algorithm and timestamp for traceability

### Directory Processing State

```bash
# Global state variables for statistics
TOTAL_DIRECTORIES=0
PROCESSED_DIRECTORIES=0  
TOTAL_FILES=0
PROCESSED_FILES=0
TOTAL_BYTES=0
PROCESSED_BYTES=0
ERROR_COUNT=0
MISMATCH_COUNT=0
MISSING_CHECKSUM_FILES=0
MISSING_CHECKSUM_DIRS=0
START_TIME=0
END_TIME=0
```

**Statistics Tracking**:
- File and directory counts for progress reporting
- Byte counts for data volume tracking
- Timing measurements for performance analysis
- Error and mismatch counts for quality reporting
- Missing checksum tracking for verification operations

## Error Handling

### Error Categories

1. **System Errors**: Missing commands, permission issues, disk space
2. **Input Errors**: Invalid arguments, non-existent directories
3. **Processing Errors**: Corrupted files, interrupted operations
4. **Verification Errors**: Hash mismatches, missing checksum files

### Error Response Strategy

- **Graceful Degradation**: Continue processing other files when individual files fail
- **Clear Messaging**: Provide specific error descriptions with file paths
- **Appropriate Exit Codes**: 
  - 0: Complete success
  - 1: Checksum mismatches detected
  - 2: Missing checksum files during verification
  - 3: Invalid command-line arguments
  - 4: Unsupported algorithm specified
  - 5: Required system commands missing
  - 6: File system errors (permission denied, disk full, I/O errors)
  - 7: Target directory does not exist or is inaccessible
  - 8: Partial success with recoverable errors

### Recovery Mechanisms

- Skip files with permission errors and continue
- Create partial checksum files when some files are inaccessible
- Provide option to resume interrupted operations

## Testing Strategy

The testing approach combines unit testing for individual functions with property-based testing for comprehensive validation across diverse inputs and edge cases.

### Unit Testing

Unit tests will validate specific examples and edge cases:

- Command-line argument parsing with various input combinations
- Platform detection on different operating systems
- Error handling for permission denied, missing files, and corrupted data
- Checksum file format parsing and generation
- Integration between modules

### Property-Based Testing

Property-based tests will verify universal correctness properties using a shell testing framework with randomized inputs. Each test will run a minimum of 100 iterations to ensure comprehensive coverage.

**Testing Framework**: Use `bats-core` (Bash Automated Testing System) with custom property test helpers for generating random directory structures and file contents.

**Test Configuration**: Each property test will include a comment tag referencing the design document property:
```bash
# Feature: directory-checksum-manager, Property 1: Checksum generation consistency
```

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

Based on the requirements analysis, the following correctness properties must be validated through property-based testing:

### Property 1: Comprehensive Checksum Generation with Algorithm Support
*For any* directory tree structure and any supported algorithm (MD5, SHA1, SHA256, CRC32), when the checksum manager generates checksums, it should create an algorithm-specific checksum file in each directory containing valid hashes for all local files in that directory, and recursively process all subdirectories.
**Validates: Requirements 1.1, 1.2, 1.6, 1.7, 2.1, 2.2, 2.3, 2.4**

### Property 2: Algorithm Selection and Default Behavior
*For any* supported algorithm specification (md5, sha1, sha256, crc, or no specification), the checksum manager should use the correct algorithm, create appropriately named checksum files, default to SHA256 when no algorithm is specified, and reject invalid algorithm specifications with appropriate error messages.
**Validates: Requirements 2.1, 2.2, 2.3, 2.4, 2.5, 2.6**

### Property 3: Selective Checksum Regeneration with RenewMissing
*For any* directory containing existing algorithm-specific checksum files, the checksum manager should skip regeneration unless the --renew flag is provided, recalculate all checksums when --renew is used, and when --renewmissing is used, calculate only missing checksums while preserving existing entries.
**Validates: Requirements 1.3, 1.4, 1.5, 5.3**

### Property 4: Comprehensive Statistics Collection for Generation
*For any* checksum generation operation, the system should accurately track and display the number of files processed, total amount of data processed in bytes, compute time, and present this information in a clear formatted summary upon completion.
**Validates: Requirements 1.8, 3.1, 3.2, 3.3, 3.8**

### Property 5: Comprehensive Checksum Verification with Algorithm Support
*For any* directory tree with algorithm-specific checksum files, when using --check mode, the system should verify all files against their checksums using the correct algorithm, report any mismatches or changes, confirm when all files are intact, and warn about missing checksum files for the specified algorithm.
**Validates: Requirements 4.1, 4.2, 4.3, 4.4**

### Property 6: Comprehensive Statistics Collection for Verification
*For any* checksum verification operation, the system should accurately track and display the number of files processed, total amount of data processed in bytes, compute time, count of files or directories with missing checksums, and present this information in a clear formatted summary upon completion.
**Validates: Requirements 4.6, 3.4, 3.5, 3.6, 3.7, 3.8**

### Property 7: Comprehensive Exit Code Behavior for Batch Operations
*For any* execution scenario (success, checksum mismatches, missing checksums, invalid arguments, unsupported algorithms, missing commands, file system errors, inaccessible directories, partial success), the checksum manager should exit with the appropriate specific exit code (0-8) to enable reliable batch processing and automation.
**Validates: Requirements 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 4.8, 4.9, 5.6**

### Property 8: Command Line Interface Validation with Extended Options
*For any* combination of command-line arguments, the system should correctly parse directory paths, validate algorithm selections, handle mutually exclusive flags (--check, --renew, and --renewmissing cannot be combined), reject invalid arguments with usage information and appropriate exit codes, and process --help requests appropriately.
**Validates: Requirements 6.1, 6.2, 6.3, 6.4, 6.5, 6.6, 6.7**

### Property 9: Robust Error Handling with Algorithm Validation
*For any* error condition (non-existent directories, permission errors, missing system commands, unsupported algorithms), the checksum manager should provide clear error messages, validate algorithm support on the current platform, handle recoverable errors gracefully by continuing with accessible files, exit with appropriate specific error codes, and distinguish between fatal and recoverable errors.
**Validates: Requirements 7.1, 7.2, 7.3, 7.4, 7.5, 2.6, 2.7**

### Property 10: Cross-Platform Algorithm Command Detection
*For any* supported operating system (Linux, macOS) and any supported algorithm, the system should automatically detect and use the appropriate platform-specific checksum command (md5sum/md5, sha1sum/shasum -a 1, sha256sum/shasum -a 256, cksum/cksum), validate command availability before proceeding, and exit with appropriate error codes when commands are missing.
**Validates: Requirements 8.1, 8.2, 8.3, 8.4, 2.7**

### Property 11: Consistent Output Formatting with Algorithm and Statistics Information
*For any* operation mode (generate, verify, simple verbose -v, detailed verbose -vv) and any algorithm, the system should provide consistent progress reporting, distinguish between informational messages, warnings, and errors, display appropriate status information for each processed directory, clearly indicate which algorithm is being used, display comprehensive statistics upon completion, and include exit code documentation in help output. Simple verbose mode should show only processed files and checksums, while detailed verbose mode should show comprehensive processing information.
**Validates: Requirements 9.1, 9.2, 9.3, 9.4, 9.5, 9.6, 4.10**

### Property 12: Algorithm-Specific Checksum File Round-Trip Consistency
*For any* valid directory structure and any supported algorithm, generating checksums with that algorithm and then immediately verifying them using the same algorithm should result in successful verification with no mismatches reported, statistics should be consistent between operations, and exit codes should reflect the success of both operations.
**Validates: Requirements 1.1, 5.1** (Round-trip property for algorithm-specific checksum generation/verification)

### Property 13: Symbolic Link Handling Consistency Across Algorithms  
*For any* directory containing symbolic links and any supported algorithm, the checksum manager should handle symbolic links consistently according to its configuration (skip or follow) without causing errors or inconsistent behavior, regardless of the selected algorithm, and exit with appropriate codes when symbolic link issues occur.
**Validates: Requirements 7.4**

### Property 14: Statistics Accuracy and Consistency
*For any* operation (generation or verification), the collected statistics should be mathematically consistent (file counts should match processed files, byte counts should sum correctly, timing should be reasonable), and the same directory processed multiple times should yield consistent statistics.
**Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.8**

### Property 15: Header Management and Version Tracking
*For any* script modification or version update, the header management system should maintain accurate author information, copyright notices, version numbers, and changelog entries while preserving the shebang line and script functionality.
**Validates: Requirements 10.1, 10.2, 10.3, 10.4, 10.5**

### Property 16: Shell Framework Compliance and Security
*For any* shell script implementation, the framework compliance module should enforce proper error handling options (set -euo pipefail), variable quoting, input validation, and structured code organization to ensure security and portability.
**Validates: Requirements 12.1, 12.2, 12.3, 12.4, 12.5**

## Error Handling

### Error Classification and Response

**System Environment Errors**:
- Missing checksum commands (sha256sum/shasum): Exit with code 3 and clear installation instructions
- Insufficient disk space: Report error and exit gracefully
- Platform detection failure: Fall back to manual command detection

**File System Errors**:
- Non-existent target directory: Exit with code 3 and specific error message
- Permission denied (read): Skip file, log warning, continue processing
- Permission denied (write): Exit with code 3 for checksum file creation failures
- Corrupted checksum files: Report specific parsing errors and skip affected directories

**Operational Errors**:
- Interrupted operations: Ensure partial checksum files are either complete or removed
- Hash calculation failures: Skip affected files and report errors
- Invalid command-line arguments: Display usage and exit with code 3

### Recovery and Continuation Strategies

- **Graceful Degradation**: Continue processing when individual files fail
- **Atomic Operations**: Ensure checksum files are written completely or not at all
- **Progress Preservation**: Allow resumption of interrupted operations by detecting existing checksum files
- **Clear Error Reporting**: Provide file-specific error messages with full paths

## Testing Strategy

### Dual Testing Approach

The testing strategy employs both unit tests and property-based tests as complementary approaches:

- **Unit tests**: Verify specific examples, edge cases, and error conditions
- **Property tests**: Verify universal properties across all inputs through randomization
- **Integration**: Both approaches together provide comprehensive coverage

### Unit Testing Focus Areas

Unit tests will validate specific scenarios and edge cases:

- Command-line parsing with specific argument combinations
- Platform detection on known operating systems  
- Error handling for specific permission scenarios
- Checksum file format parsing with malformed inputs
- Integration between platform detection and checksum generation modules

### Property-Based Testing Configuration

**Testing Framework**: `bats-core` (Bash Automated Testing System) with custom property test helpers

**Test Configuration**:
- Minimum 100 iterations per property test
- Each test tagged with: **Feature: directory-checksum-manager, Property {number}: {property_text}**
- Random directory structure generation with varying depths and file counts
- Random file content generation for checksum validation
- Cross-platform test execution on both Linux and macOS environments

**Property Test Implementation**:
- Generate random directory trees within `/data/testdir` with 1-50 directories and 1-100 files
- Create files with random content (1KB to 1MB) for checksum testing
- Test with various permission scenarios (readable, writable, executable combinations)
- Validate checksum file format consistency across all generated scenarios
- Test interruption and resumption scenarios with partial operations

**Test Data Generation**:
- **Test Location**: All tests must use `/data/testdir` directory exclusively
- Directory names: Random alphanumeric strings with special characters
- File names: Include spaces, unicode characters, and edge cases
- File content: Binary and text data with various encodings
- Permission combinations: All valid Unix permission combinations
- Symbolic links: Various link types and targets (valid, broken, circular)

Each property-based test will validate the universal correctness properties defined above, ensuring the checksum manager behaves correctly across the full range of possible inputs and system states.
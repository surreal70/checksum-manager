# Implementation Plan: Directory Checksum Manager

## Overview

Implementation of a POSIX-compatible shell script that provides comprehensive checksum management for directory trees using multiple hash algorithms (MD5, SHA1, SHA256, CRC32). The implementation will be built incrementally, starting with core functionality and adding advanced features progressively.

## Tasks

- [x] 1. Set up project structure and core script foundation
  - Create main script file `checksum-manager.sh` with proper shebang and basic structure
  - Implement command-line argument parsing for directory path, --algorithm, --check, --renew, --renewmissing, -v, -vv, --help flags
  - Add input validation for directory existence, algorithm selection, and argument conflicts (--check, --renew, --renewmissing are mutually exclusive)
  - Set up comprehensive error handling framework with specific exit codes (0-8)
  - Implement algorithm validation and default to SHA256 when no algorithm specified
  - Initialize statistics collection framework
  - Create exit code management system for batch operation support
  - _Requirements: 6.1, 6.2, 6.3, 6.4, 6.5, 6.6, 6.7, 6.8, 6.9, 7.1, 2.5, 2.6, 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 4.8, 4.9, 4.10_

- [x] 1.1 Write unit tests for command-line parsing and exit codes
  - Test valid and invalid argument combinations including algorithm selection and new --renewmissing flag
  - Test help flag functionality
  - Test error handling for non-existent directories and invalid algorithms with specific exit codes
  - Test default algorithm behavior (SHA256 when no --algorithm specified)
  - Test mutual exclusivity of --check, --renew, and --renewmissing flags
  - Test verbosity levels (-v for simple verbose, -vv for detailed verbose)
  - Test all exit code scenarios (0-8) for proper batch operation support
  - _Requirements: 6.1, 6.2, 6.3, 6.4, 6.5, 6.6, 6.7, 6.8, 6.9, 7.1, 2.5, 2.6, 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 4.8, 4.9, 4.10_

- [x] 2. Implement algorithm selection and platform detection
  - Create algorithm validation function for md5, sha1, sha256, crc algorithms
  - Implement platform detection function using `uname -s`
  - Create algorithm-to-command mapping for Linux (md5sum, sha1sum, sha256sum, cksum) and macOS (md5, shasum -a 1, shasum -a 256, cksum)
  - Add validation that required checksum commands are available for selected algorithm
  - Handle unsupported algorithms and missing commands with clear error messages
  - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.6, 2.7, 6.1, 6.2, 6.3, 6.4_

- [x] 2.1 Write property test for algorithm selection and platform detection
  - **Property 2: Algorithm Selection and Default Behavior**
  - **Validates: Requirements 2.1, 2.2, 2.3, 2.4, 2.5, 2.6**
  - **Property 10: Cross-Platform Algorithm Command Detection**
  - **Validates: Requirements 8.1, 8.2, 8.3, 8.4, 2.7**

- [x] 2.2 Write unit tests for algorithm and platform-specific scenarios
  - Test Linux command mapping for all algorithms (md5sum, sha1sum, sha256sum, cksum)
  - Test macOS command mapping for all algorithms (md5, shasum variants, cksum)
  - Test error handling for missing commands and unsupported algorithms with proper exit codes
  - Test default algorithm selection (SHA256)
  - _Requirements: 8.1, 8.2, 8.4, 2.5, 2.6, 2.7, 4.4, 4.5_

- [x] 3. Implement core checksum generation functionality with statistics tracking
  - Create directory traversal function that processes directories recursively
  - Implement algorithm-specific checksum calculation for individual files
  - Create algorithm-specific checksum file generation with proper format and naming (checksums.md5, checksums.sha1, checksums.sha256, checksums.crc)
  - Add logic to skip existing algorithm-specific checksum files unless --renew flag is used
  - Implement --renewmissing functionality to calculate only missing checksums while preserving existing ones
  - Handle symbolic links appropriately (skip by default)
  - Include algorithm information in checksum file headers
  - Implement statistics collection (file count, data volume, timing) during generation
  - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 6.4, 2.1, 2.2, 2.3, 2.4, 3.1, 3.2, 3.3_

- [x] 3.1 Write property test for comprehensive checksum generation with algorithm support
  - **Property 1: Comprehensive Checksum Generation with Algorithm Support**
  - **Validates: Requirements 1.1, 1.2, 1.6, 1.7, 2.1, 2.2, 2.3, 2.4**

- [x] 3.2 Write property test for selective regeneration including renewmissing
  - **Property 3: Selective Checksum Regeneration with RenewMissing**
  - **Validates: Requirements 1.3, 1.4, 1.5, 6.3**

- [x] 3.3 Write property test for statistics collection during generation
  - **Property 4: Comprehensive Statistics Collection for Generation**
  - **Validates: Requirements 1.8, 3.1, 3.2, 3.3, 3.8**

- [x] 3.4 Write property test for symbolic link handling
  - **Property 13: Symbolic Link Handling Consistency Across Algorithms**
  - **Validates: Requirements 7.4**

- [x] 4. Checkpoint - Ensure checksum generation works correctly
  - Ensure all tests pass, ask the user if questions arise.

- [x] 5. Implement checksum verification functionality with statistics tracking
  - Create algorithm-specific checksum file reading and parsing functionality
  - Implement file verification against stored checksums using the correct algorithm
  - Add detection and reporting of changed/corrupted files with appropriate exit codes
  - Handle missing algorithm-specific checksum files with appropriate warnings and exit codes
  - Report verification success when all files are intact
  - Ensure verification uses the same algorithm as the checksum file
  - Implement statistics collection (file count, data volume, timing, missing checksums) during verification
  - Set proper exit codes for different verification outcomes (success, mismatches, missing checksums)
  - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5, 5.6, 5.7, 3.4, 3.5, 3.6, 3.7, 4.1, 4.2_

- [x] 5.1 Write property test for comprehensive verification with algorithm support
  - **Property 5: Comprehensive Checksum Verification with Algorithm Support**
  - **Validates: Requirements 5.1, 5.2, 5.3, 5.4**

- [x] 5.2 Write property test for statistics collection during verification
  - **Property 6: Comprehensive Statistics Collection for Verification**
  - **Validates: Requirements 5.6, 3.4, 3.5, 3.6, 3.7, 3.8**

- [x] 5.3 Write property test for algorithm-specific round-trip consistency
  - **Property 12: Algorithm-Specific Checksum File Round-Trip Consistency**
  - **Validates: Requirements 1.1, 5.1**

- [x] 6. Implement robust error handling and recovery with comprehensive exit codes
  - Add graceful handling of permission errors (continue with accessible files, exit code 6 for fatal file system errors)
  - Implement proper error reporting for write permission failures with specific exit codes
  - Add validation for system requirements and algorithm support with appropriate exit codes (4, 5)
  - Ensure atomic operations for algorithm-specific checksum file creation
  - Handle algorithm-specific command availability validation with exit code 5
  - Implement exit code priority logic for multiple error conditions
  - Add partial success handling with exit code 8 for recoverable errors
  - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5, 2.6, 2.7, 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 4.8, 4.9_

- [x] 6.1 Write property test for error handling with comprehensive exit codes
  - **Property 9: Robust Error Handling with Algorithm Validation**
  - **Validates: Requirements 7.1, 7.2, 7.3, 7.4, 7.5, 2.6, 2.7**

- [x] 7. Implement output formatting and progress reporting with comprehensive statistics
  - Create consistent message formatting for info, warnings, and errors
  - Add progress reporting for directory processing with algorithm information
  - Implement simple verbose mode (-v) with file names and checksums only
  - Implement detailed verbose mode (-vv) with comprehensive file-level information including algorithm used
  - Add verification status reporting for each directory with algorithm details
  - Ensure consistent output formatting across all operations and algorithms
  - Display which algorithm is being used in all relevant messages
  - Implement comprehensive statistics display upon operation completion
  - Format statistics clearly with file counts, data volumes, timing, and missing checksum information
  - _Requirements: 8.1, 8.2, 8.3, 8.4, 8.5, 8.6, 3.8, 9.4, 9.5_

- [x] 7.1 Write property test for output formatting with comprehensive statistics
  - **Property 11: Consistent Output Formatting with Algorithm and Statistics Information**
  - **Validates: Requirements 9.1, 9.2, 9.3, 9.4, 9.5, 9.6, 4.10**

- [x] 7.2 Write property test for statistics accuracy and consistency
  - **Property 14: Statistics Accuracy and Consistency**
  - **Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.8**

- [x] 8. Implement comprehensive exit code management and final integration
  - Ensure proper exit codes for all scenarios (0=success, 1=mismatches, 2=missing checksums, 3=invalid args, 4=unsupported algorithm, 5=missing commands, 6=file system errors, 7=inaccessible directory, 8=partial success)
  - Implement exit code priority logic for handling multiple error conditions
  - Wire together all components into cohesive workflow
  - Add final validation of command-line interface behavior with algorithm support and new --renewmissing flag
  - Test integration between generation and verification modes across all algorithms
  - Ensure statistics are properly collected and displayed for all operation modes
  - Add exit code documentation to help output for batch operation support
  - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 4.8, 4.9, 4.10, 6.1, 6.2, 6.3_

- [x] 8.1 Write property test for comprehensive exit code behavior
  - **Property 7: Comprehensive Exit Code Behavior for Batch Operations**
  - **Validates: Requirements 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 4.8, 4.9, 5.6**

- [x] 8.2 Write property test for command-line interface with extended options
  - **Property 8: Command Line Interface Validation with Extended Options**
  - **Validates: Requirements 6.1, 6.2, 6.3, 6.4, 6.5, 6.6, 6.7**

- [x] 9. Final testing and validation checkpoint
  - Run complete test suite including all property-based tests across all algorithms
  - Validate cross-platform compatibility on available systems for all supported algorithms
  - Test algorithm-specific file naming and format consistency
  - Test statistics collection accuracy across different directory structures and file sizes
  - Test --renewmissing functionality with various partial checksum scenarios
  - Test all exit code scenarios (0-8) for proper batch operation support
  - Validate exit code priority logic with multiple error conditions
  - Test integration with batch scripts and automation scenarios
  - Ensure all requirements are met and documented
  - Ensure all tests pass, ask the user if questions arise.

- [x] 10. Implement header management and version tracking
  - Create standardized header block with author information "Engineered by Andreas Huemmer [andreas.huemmer@adminsend.de]"
  - Add copyright notice with current year and MIT license reference
  - Implement version tracking system starting at 1.0.0
  - Create changelog management for tracking script modifications
  - Ensure header placement after shebang line while preserving functionality
  - _Requirements: 10.1, 10.2, 10.3, 10.4, 10.5_

- [x] 10.1 Write property test for header management
  - **Property 15: Header Management and Version Tracking**
  - **Validates: Requirements 10.1, 10.2, 10.3, 10.4, 10.5**

- [x] 11. Implement shell framework compliance and security
  - Enforce proper shell options (set -euo pipefail) for error handling
  - Implement comprehensive variable quoting throughout the script
  - Add robust input validation for all user parameters and file paths
  - Structure code with proper function documentation and comments
  - Ensure POSIX compatibility where required for portability
  - _Requirements: 12.1, 12.2, 12.3, 12.4, 12.5_

- [x] 11.1 Write property test for shell framework compliance
  - **Property 16: Shell Framework Compliance and Security**
  - **Validates: Requirements 12.1, 12.2, 12.3, 12.4, 12.5**

- [x] 12. Generate comprehensive project documentation
  - Create README.md with project overview, installation instructions, and usage examples
  - Document all supported algorithms (MD5, SHA1, SHA256, CRC32) and their use cases
  - Include comprehensive command-line options documentation with examples
  - Document all exit codes (0-8) for batch operation integration
  - Add statistics features documentation and example outputs
  - Include shell-specific execution instructions and requirements
  - Document MIT license and author information
  - _Requirements: 11.1, 11.2, 11.3, 11.4, 11.5_

- [x] 13. Final integration and compliance validation
  - Validate complete integration of all modules (checksum, statistics, headers, framework compliance)
  - Test header management with version updates and changelog entries
  - Validate shell framework compliance across all script functions
  - Test README generation and documentation completeness
  - Ensure MIT license compliance and proper attribution
  - Run comprehensive test suite including new compliance tests
  - Ensure all tests pass, ask the user if questions arise.

## Notes

- Each task references specific requirements for traceability
- Property tests validate universal correctness properties with minimum 100 iterations each
- Unit tests validate specific examples and edge cases
- **All testing must use `/data/testdir` directory exclusively**
- Checkpoints ensure incremental validation throughout development
- The script will support multiple hash algorithms: MD5, SHA1, SHA256 (default), and CRC32
- Algorithm-specific checksum files will be created (checksums.md5, checksums.sha1, checksums.sha256, checksums.crc)
- Statistics collection includes file counts, data volumes, timing, and missing checksum tracking
- The --renewmissing flag provides selective checksum generation while preserving existing entries
- **Comprehensive exit codes (0-8) support reliable batch operations and automation**
- Exit code priority logic handles multiple error conditions appropriately
- **Author and copyright headers will be managed with version tracking and changelog**
- **Shell framework compliance ensures security, portability, and maintainability**
- **MIT license applies to all project components**
- **Comprehensive README.md documentation will be generated**
- The script will be implemented as a single executable file for easy deployment
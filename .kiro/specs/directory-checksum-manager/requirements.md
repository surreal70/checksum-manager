# Requirements Document

## Introduction

A shell application that creates and manages checksum files for directory trees using multiple hash algorithms (MD5, SHA1, SHA256, CRC). The system provides functionality to generate checksums for all files in a directory structure, store them in respective directories, and verify file integrity against existing checksums.

## Glossary

- **Checksum_Manager**: The main shell script application
- **Checksum_File**: A file containing hash values for files in a directory (named based on algorithm: checksums.md5, checksums.sha1, checksums.sha256, checksums.crc)
- **Target_Directory**: The directory tree specified as the primary argument to operate on
- **File_Hash**: The hash value calculated for a specific file using the selected algorithm
- **Hash_Algorithm**: The cryptographic or checksum algorithm used (MD5, SHA1, SHA256, or CRC)
- **Processing_Statistics**: Metrics collected during operation including file count, data volume, and compute time
- **Missing_Checksums**: Files or directories that lack checksum files for the specified algorithm
- **Simple_Verbose_Mode**: Output mode (-v) that displays only processed file names and their checksums
- **Detailed_Verbose_Mode**: Output mode (-vv) that displays comprehensive processing information including internal operations

## Requirements

### Requirement 1: Generate Directory Checksums

**User Story:** Als Systemadministrator möchte ich Checksummen mit verschiedenen Hash-Algorithmen für alle Dateien in einem Verzeichnisbaum erstellen, damit ich die Integrität der Dateien mit dem für meinen Anwendungsfall geeigneten Algorithmus überwachen kann.

#### Acceptance Criteria

1. WHEN the script is executed with a directory path, THE Checksum_Manager SHALL calculate hashes using the specified algorithm for all files in the directory tree
2. WHEN checksums are calculated, THE Checksum_Manager SHALL create a checksum file in each directory containing hashes for files in that specific directory
3. WHEN a checksum file already exists for the specified algorithm in a directory, THE Checksum_Manager SHALL skip checksum calculation unless the --renew flag is provided
4. WHEN the --renew flag is provided, THE Checksum_Manager SHALL recalculate all checksums regardless of existing checksum files
5. WHEN the --renewmissing flag is provided, THE Checksum_Manager SHALL calculate checksums only for files missing from existing checksum files while keeping existing checksums untouched
6. THE Checksum_Manager SHALL traverse subdirectories recursively and create checksum files in each subdirectory
7. THE Checksum_Manager SHALL use SHA256 as the default algorithm when no algorithm is specified
8. WHEN checksum generation completes, THE Checksum_Manager SHALL display statistics including number of files processed, amount of data processed, and compute time

### Requirement 2: Hash Algorithm Selection

**User Story:** Als Benutzer möchte ich zwischen verschiedenen Hash-Algorithmen wählen können, damit ich den für meinen Anwendungsfall am besten geeigneten Algorithmus verwenden kann.

#### Acceptance Criteria

1. WHEN the --algorithm flag is provided with "md5", THE Checksum_Manager SHALL use MD5 hashing and create checksums.md5 files
2. WHEN the --algorithm flag is provided with "sha1", THE Checksum_Manager SHALL use SHA1 hashing and create checksums.sha1 files
3. WHEN the --algorithm flag is provided with "sha256", THE Checksum_Manager SHALL use SHA256 hashing and create checksums.sha256 files
4. WHEN the --algorithm flag is provided with "crc", THE Checksum_Manager SHALL use CRC32 hashing and create checksums.crc files
5. WHEN no algorithm is specified, THE Checksum_Manager SHALL default to SHA256
6. WHEN an unsupported algorithm is specified, THE Checksum_Manager SHALL display an error message and exit
7. THE Checksum_Manager SHALL validate that the required command for the selected algorithm is available on the system

### Requirement 3: Statistics Collection and Reporting

**User Story:** Als Benutzer möchte ich detaillierte Statistiken über die Verarbeitung erhalten, damit ich die Leistung und den Umfang der Operation verstehen kann.

#### Acceptance Criteria

1. WHEN generating checksums, THE Checksum_Manager SHALL collect and track the number of files processed
2. WHEN generating checksums, THE Checksum_Manager SHALL collect and track the total amount of data processed in bytes
3. WHEN generating checksums, THE Checksum_Manager SHALL measure and track the total compute time
4. WHEN verifying checksums, THE Checksum_Manager SHALL collect and track the number of files processed
5. WHEN verifying checksums, THE Checksum_Manager SHALL collect and track the total amount of data processed in bytes
6. WHEN verifying checksums, THE Checksum_Manager SHALL measure and track the total compute time
7. WHEN verifying checksums, THE Checksum_Manager SHALL count and track files or directories with missing checksum files
8. WHEN operations complete, THE Checksum_Manager SHALL display all collected statistics in a clear, formatted summary

### Requirement 4: Exit Code Management for Batch Operations

**User Story:** Als Systemadministrator möchte ich eindeutige Exit-Codes für verschiedene Fehlersituationen erhalten, damit ich das Tool in Batch-Operationen und Automatisierungsskripten zuverlässig verwenden kann.

#### Acceptance Criteria

1. WHEN all operations complete successfully, THE Checksum_Manager SHALL exit with code 0
2. WHEN checksum mismatches are detected during verification, THE Checksum_Manager SHALL exit with code 1
3. WHEN checksum files are missing during verification, THE Checksum_Manager SHALL exit with code 2
4. WHEN invalid command-line arguments are provided, THE Checksum_Manager SHALL exit with code 3
5. WHEN unsupported algorithms are specified, THE Checksum_Manager SHALL exit with code 4
6. WHEN required system commands are missing, THE Checksum_Manager SHALL exit with code 5
7. WHEN file system errors occur (permission denied, disk full), THE Checksum_Manager SHALL exit with code 6
8. WHEN the target directory does not exist or is inaccessible, THE Checksum_Manager SHALL exit with code 7
9. WHEN partial operations complete with some errors but overall success, THE Checksum_Manager SHALL exit with code 8
10. THE Checksum_Manager SHALL document all exit codes in help output and error messages

### Requirement 5: Verify File Integrity

**User Story:** Als Systemadministrator möchte ich die Integrität von Dateien gegen vorhandene Checksummen prüfen, damit ich Dateiänderungen oder -beschädigungen erkennen kann.

#### Acceptance Criteria

1. WHEN the --check flag is provided, THE Checksum_Manager SHALL verify all files against their corresponding checksum files
2. WHEN verifying checksums, THE Checksum_Manager SHALL report files that have changed or are corrupted
3. WHEN a checksum file is missing during verification, THE Checksum_Manager SHALL warn the user about the missing checksum file
4. WHEN verification is successful, THE Checksum_Manager SHALL report that all files are intact
5. THE Checksum_Manager SHALL exit with appropriate status codes (0 for success, non-zero for failures or mismatches)
6. THE Checksum_Manager SHALL use distinct exit codes for different failure scenarios to support batch operations and automation
7. WHEN checksum verification completes, THE Checksum_Manager SHALL display statistics including number of files processed, amount of data processed, compute time, and count of files or directories with missing checksums

### Requirement 6: Command Line Interface

**User Story:** Als Benutzer möchte ich eine klare Kommandozeilenschnittstelle verwenden, damit ich das Tool einfach und effizient bedienen kann.

#### Acceptance Criteria

1. THE Checksum_Manager SHALL accept a directory path as the primary positional argument
2. WHEN the --renew flag is provided, THE Checksum_Manager SHALL force recalculation of existing checksums
3. WHEN the --renewmissing flag is provided, THE Checksum_Manager SHALL calculate only missing checksums while preserving existing ones
4. WHEN the --check flag is provided, THE Checksum_Manager SHALL verify files against existing checksums instead of generating new ones
5. WHEN the --algorithm flag is provided, THE Checksum_Manager SHALL use the specified hash algorithm
6. WHEN the -v flag is provided, THE Checksum_Manager SHALL display simple verbose output showing processed files and their checksums
7. WHEN the -vv flag is provided, THE Checksum_Manager SHALL display detailed verbose output with comprehensive processing information
8. WHEN invalid arguments are provided, THE Checksum_Manager SHALL display usage information and exit with error code
9. THE Checksum_Manager SHALL provide help information when --help flag is used

### Requirement 7: Error Handling and Validation

**User Story:** Als Benutzer möchte ich aussagekräftige Fehlermeldungen erhalten, damit ich Probleme schnell identifizieren und beheben kann.

#### Acceptance Criteria

1. WHEN the target directory does not exist, THE Checksum_Manager SHALL display an error message and exit
2. WHEN the script lacks read permissions for files, THE Checksum_Manager SHALL report permission errors and continue with accessible files
3. WHEN the script lacks write permissions for creating checksum files, THE Checksum_Manager SHALL report the error and exit
4. WHEN encountering symbolic links, THE Checksum_Manager SHALL handle them appropriately (follow or skip based on configuration)
5. THE Checksum_Manager SHALL validate that required system commands for the selected algorithm are available

### Requirement 8: Cross-Platform Compatibility

**User Story:** Als Entwickler möchte ich das Tool auf verschiedenen Unix-Systemen verwenden können, damit ich eine konsistente Arbeitsumgebung habe.

#### Acceptance Criteria

1. THE Checksum_Manager SHALL work on Linux systems with md5sum, sha1sum, sha256sum, and cksum commands
2. THE Checksum_Manager SHALL work on macOS systems with md5, shasum -a 1, shasum -a 256, and cksum commands
3. THE Checksum_Manager SHALL detect the available checksum commands automatically for each algorithm
4. WHEN no compatible checksum command is found for the selected algorithm, THE Checksum_Manager SHALL display an error and exit
5. THE Checksum_Manager SHALL use POSIX-compatible shell constructs for maximum portability

### Requirement 9: Output and Logging

**User Story:** Als Benutzer möchte ich informative Ausgaben über den Fortschritt und die Ergebnisse erhalten, damit ich den Status der Operation verstehen kann.

#### Acceptance Criteria

1. WHEN generating checksums, THE Checksum_Manager SHALL display progress information for processed directories
2. WHEN verifying checksums, THE Checksum_Manager SHALL report the verification status for each directory
3. THE Checksum_Manager SHALL use consistent output formatting for all messages and indicate which algorithm is being used
4. WHEN operating in simple verbose mode (-v), THE Checksum_Manager SHALL display only processed file names and their generated checksums
5. WHEN operating in detailed verbose mode (-vv), THE Checksum_Manager SHALL display comprehensive information about each processed file including algorithm used, file sizes, directory processing details, and internal operations
6. THE Checksum_Manager SHALL distinguish between informational messages, warnings, and errors in output formatting
7. WHEN operations complete, THE Checksum_Manager SHALL display comprehensive statistics including processing metrics and timing information

### Requirement 10: Author and Copyright Header Management

**User Story:** Als Entwickler möchte ich automatisch Autor- und Copyright-Informationen zu meinen Shell-Skripten hinzufügen, damit die Urheberschaft und rechtlichen Aspekte klar dokumentiert sind.

#### Acceptance Criteria

1. WHEN the checksum manager script is created, THE Metadata System SHALL add a header block containing author information "Engineered by Andreas Huemmer [andreas.huemmer@adminsend.de]"
2. WHEN a header block is created, THE Metadata System SHALL include a copyright notice with the current year and MIT license reference
3. WHEN processing the shell script, THE Metadata System SHALL use hash (#) comment syntax for the header block
4. WHEN the script is updated, THE Metadata System SHALL update version information and changelog entries
5. WHEN adding headers, THE Metadata System SHALL preserve the shebang line and existing functionality

### Requirement 11: README Generation and Documentation

**User Story:** Als Entwickler möchte ich automatisch eine umfassende README.md-Datei für das Checksum-Manager-Projekt generieren lassen, damit die Dokumentation vollständig und konsistent ist.

#### Acceptance Criteria

1. WHEN the README generator is executed, THE System SHALL analyze the shell script structure and create a comprehensive README.md file
2. WHEN the README is generated, THE System SHALL include project overview, installation instructions, usage examples, and command-line options
3. WHEN shell script features are detected, THE System SHALL provide shell-specific execution instructions and examples
4. WHEN the README is created, THE System SHALL document all supported algorithms, exit codes, and statistics features
5. WHEN the README exists, THE System SHALL warn before overwriting and request confirmation

### Requirement 12: Unix Shell Scripting Framework Compliance

**User Story:** Als Entwickler möchte ich sicherstellen, dass das Checksum-Manager-Skript den Unix Shell Scripting Framework Standards entspricht, damit es sicher, wartbar und portabel ist.

#### Acceptance Criteria

1. WHEN the shell script is created, THE Shell Framework SHALL use proper shebang line (#!/bin/bash) and error handling options (set -euo pipefail)
2. WHEN variables are used, THE Shell Framework SHALL enforce proper variable quoting to handle spaces and special characters
3. WHEN the script processes file paths, THE Shell Framework SHALL always use proper quoting and path validation
4. WHEN user input is processed, THE Shell Framework SHALL validate all parameters before use
5. WHEN the script is structured, THE Shell Framework SHALL include standardized header comments, function documentation, and clear code organization
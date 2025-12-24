# Directory Checksum Manager

**Engineered by Andreas Huemmer [andreas.huemmer@adminsend.de]**

A comprehensive shell-based checksum management tool for directory trees supporting multiple hash algorithms (MD5, SHA1, SHA256, CRC32) with advanced statistics collection and batch operation support.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Shell](https://img.shields.io/badge/Shell-Bash-green.svg)](https://www.gnu.org/software/bash/)
[![Platform](https://img.shields.io/badge/Platform-Linux%20%7C%20macOS-blue.svg)](https://github.com/your-repo/directory-checksum-manager)

## Overview

The Directory Checksum Manager provides robust file integrity verification and checksum generation for directory structures. It creates algorithm-specific checksum files in each directory, supports verification operations, and includes comprehensive statistics reporting. The tool is designed for both interactive use and automated batch operations with detailed exit codes for reliable scripting integration.

## Features

- **Multi-Algorithm Support**: MD5, SHA1, SHA256 (default), and CRC32 hash algorithms
- **Recursive Processing**: Automatically processes entire directory trees
- **Algorithm-Specific Files**: Creates separate checksum files (checksums.md5, checksums.sha1, checksums.sha256, checksums.crc)
- **Selective Updates**: `--renewmissing` flag calculates only missing checksums while preserving existing ones
- **Comprehensive Statistics**: File counts, data volumes, compute time, and missing checksum tracking
- **Batch Operation Support**: Detailed exit codes (0-8) for reliable automation and scripting
- **Cross-Platform**: Works on Linux (sha256sum, md5sum, etc.) and macOS (shasum, md5, etc.)
- **Shell Framework Compliance**: Follows Unix shell scripting best practices for security and portability

## Installation

### Prerequisites

#### System Requirements
- **Operating System**: Unix-like system (Linux, macOS, BSD, WSL)
- **Shell**: Bash 4.0 or later (Bash 5.0+ recommended)
- **Architecture**: Any (x86_64, ARM64, etc.)

#### Required System Commands
The tool automatically validates these commands are available:

**Linux Systems**:
```bash
# Core commands (usually pre-installed)
find stat date basename dirname

# Algorithm-specific commands
md5sum      # For MD5 algorithm
sha1sum     # For SHA1 algorithm  
sha256sum   # For SHA256 algorithm
cksum       # For CRC32 algorithm (usually pre-installed)
```

**macOS Systems**:
```bash
# Core commands (pre-installed)
find stat date basename dirname

# Algorithm-specific commands  
md5         # For MD5 algorithm (pre-installed)
shasum      # For SHA1/SHA256 algorithms (pre-installed)
cksum       # For CRC32 algorithm (pre-installed)
```

### Installation Methods

#### Method 1: Direct Download (Recommended)
```bash
# Download the script
curl -O https://raw.githubusercontent.com/your-repo/directory-checksum-manager/main/checksum-manager.sh

# Make executable
chmod +x checksum-manager.sh

# Test installation
./checksum-manager.sh --help
```

#### Method 2: Git Clone
```bash
# Clone the repository
git clone https://github.com/your-repo/directory-checksum-manager.git
cd directory-checksum-manager

# Make executable
chmod +x checksum-manager.sh

# Test installation
./checksum-manager.sh --help
```

#### Method 3: System-wide Installation
```bash
# Install to system PATH (requires sudo)
sudo cp checksum-manager.sh /usr/local/bin/checksum-manager

# Verify system installation
checksum-manager --help

# Alternative: Install to user's local bin
mkdir -p ~/.local/bin
cp checksum-manager.sh ~/.local/bin/checksum-manager
# Add ~/.local/bin to PATH if not already present
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### Installation Verification

After installation, verify all components work correctly:

```bash
# Test basic functionality
./checksum-manager.sh --help

# Test algorithm support (should show available commands)
./checksum-manager.sh --algorithm sha256 --help

# Test with a small directory
mkdir -p /tmp/test-checksum
echo "test content" > /tmp/test-checksum/test.txt
./checksum-manager.sh --algorithm sha256 /tmp/test-checksum
./checksum-manager.sh --check --algorithm sha256 /tmp/test-checksum
rm -rf /tmp/test-checksum
```

### Troubleshooting Installation

#### Missing Commands
If you encounter "command not found" errors:

**On Ubuntu/Debian**:
```bash
# Install missing hash utilities
sudo apt-get update
sudo apt-get install coreutils
```

**On CentOS/RHEL/Fedora**:
```bash
# Install missing hash utilities  
sudo yum install coreutils
# or on newer versions:
sudo dnf install coreutils
```

**On macOS**:
```bash
# Commands should be pre-installed, but if missing:
# Install Xcode Command Line Tools
xcode-select --install
```

#### Permission Issues
```bash
# If you get permission denied:
chmod +x checksum-manager.sh

# If you can't write to system directories:
# Use Method 3 with ~/.local/bin instead of /usr/local/bin
```

#### Shell Compatibility Issues
```bash
# Verify Bash version
bash --version

# If using an older Bash version, some features may not work
# Update Bash or use explicit bash invocation:
bash checksum-manager.sh [OPTIONS] DIRECTORY
```

## Usage

### Basic Syntax

```bash
./checksum-manager.sh [OPTIONS] DIRECTORY
```

### Command-Line Options

| Option | Description |
|--------|-------------|
| `--algorithm ALGO` | Use specified hash algorithm (md5\|sha1\|sha256\|crc, default: sha256) |
| `--check` | Verify files against existing checksums |
| `--renew` | Force regeneration of existing checksums |
| `--renewmissing` | Calculate only missing checksums, preserve existing ones |
| `-v` | Display simple verbose output (processed files and checksums) |
| `-vv` | Display detailed verbose output (comprehensive processing information) |
| `--verbose` | Display detailed verbose output (equivalent to -vv) |
| `--help` | Show usage information |

**Note**: The flags `--check`, `--renew`, and `--renewmissing` are mutually exclusive.

### Examples

#### Generate SHA256 checksums (default)
```bash
./checksum-manager.sh /path/to/directory
```

#### Generate MD5 checksums
```bash
./checksum-manager.sh --algorithm md5 /path/to/directory
```

#### Verify existing checksums
```bash
./checksum-manager.sh --check --algorithm sha256 /path/to/directory
```

#### Update missing checksums only
```bash
./checksum-manager.sh --renewmissing --algorithm sha256 /path/to/directory
```

#### Verbose operation with statistics
```bash
# Simple verbose mode - shows processed files and checksums
./checksum-manager.sh -v --algorithm sha256 /path/to/directory

# Detailed verbose mode - shows comprehensive processing information
./checksum-manager.sh -vv --algorithm sha256 /path/to/directory

# Alternative detailed verbose syntax
./checksum-manager.sh --verbose --algorithm sha256 /path/to/directory
```

### Shell-Specific Execution Instructions

#### Bash Requirements
- **Minimum Version**: Bash 4.0 or later (recommended: Bash 5.0+)
- **Shell Options**: The script automatically sets `set -euo pipefail` for robust error handling
- **POSIX Compatibility**: Core functionality maintains POSIX compatibility for maximum portability

#### Execution Methods

1. **Direct Execution** (recommended):
   ```bash
   # Make executable and run
   chmod +x checksum-manager.sh
   ./checksum-manager.sh [OPTIONS] DIRECTORY
   ```

2. **Explicit Bash Invocation**:
   ```bash
   # Run with explicit bash interpreter
   bash checksum-manager.sh [OPTIONS] DIRECTORY
   ```

3. **System-wide Installation**:
   ```bash
   # Install to system PATH
   sudo cp checksum-manager.sh /usr/local/bin/checksum-manager
   checksum-manager [OPTIONS] DIRECTORY
   ```

#### Shell Environment Validation
The script automatically validates:
- Required shell built-ins (`set`, `echo`, `printf`, `read`)
- Essential system commands (`find`, `stat`, `date`, `basename`, `dirname`)
- Algorithm-specific checksum commands based on platform

#### Error Handling Features
- **Automatic Error Exit**: Script terminates on any command failure (`set -e`)
- **Undefined Variable Detection**: Exits on undefined variable usage (`set -u`)
- **Pipeline Failure Detection**: Detects failures in command pipelines (`set -o pipefail`)
- **Comprehensive Input Validation**: All user inputs and file paths are validated before use

### Statistics Features and Output Examples

The Directory Checksum Manager provides comprehensive statistics for all operations:

#### Generation Statistics Example
```
Checksum Generation Complete
============================
Operation Summary:
  Files processed: 1,234
  Data processed: 45.6 MB (47,829,504 bytes)
  Compute time: 2.34 seconds
  Directories processed: 156
  Checksum files created: 156
  Empty directories: 12
  Algorithm used: SHA256
```

#### Verification Statistics Example
```
Checksum Verification Complete
==============================
Operation Summary:
  Files processed: 1,234
  Data processed: 45.6 MB (47,829,504 bytes)
  Compute time: 1.87 seconds
  Directories processed: 156
  Checksum files verified: 144
  Missing checksums: 5 files, 2 directories
  Mismatches found: 0
  Algorithm used: SHA256
```

#### Verbose Output Examples

**Simple Verbose Mode (-v)**:
```
Processing: /data/project/file1.txt
  SHA256: a1b2c3d4e5f6789012345678901234567890abcdef1234567890abcdef123456
Processing: /data/project/file2.txt
  SHA256: f6e5d4c3b2a1098765432109876543210987fedcba0987654321fedcba098765
```

**Detailed Verbose Mode (-vv)**:
```
=== Processing Directory: /data/project ===
Algorithm: SHA256
Checksum file: checksums.sha256
Files to process: 2

Processing file: file1.txt (1.2 MB)
  Calculating SHA256 hash...
  Hash: a1b2c3d4e5f6789012345678901234567890abcdef1234567890abcdef123456
  Added to checksum file

Processing file: file2.txt (856 KB)
  Calculating SHA256 hash...
  Hash: f6e5d4c3b2a1098765432109876543210987fedcba0987654321fedcba098765
  Added to checksum file

Directory processing complete: 2 files, 2.1 MB processed
```

## Supported Hash Algorithms

The Directory Checksum Manager supports four hash algorithms, each optimized for different use cases:

### Algorithm Comparison

| Algorithm | Security Level | Speed | Use Case | File Extension |
|-----------|----------------|-------|----------|----------------|
| **SHA256** | High (Cryptographically secure) | Moderate | Security-sensitive applications, digital forensics | `.sha256` |
| **SHA1** | Low (Deprecated for security) | Fast | Legacy system compatibility, faster than SHA256 | `.sha1` |
| **MD5** | Very Low (Cryptographically broken) | Fast | Legacy compatibility, basic integrity checks | `.md5` |
| **CRC32** | None (Not cryptographic) | Fastest | Basic corruption detection, performance-critical | `.crc` |

### Detailed Algorithm Information

#### SHA256 (Recommended)
- **Full Name**: Secure Hash Algorithm 256-bit
- **Output Size**: 256 bits (64 hexadecimal characters)
- **Security**: Cryptographically secure, recommended by NIST
- **Best For**: 
  - Security-sensitive applications
  - Digital forensics and evidence integrity
  - Long-term data archival
  - Compliance requirements (FIPS 140-2)
- **Example Hash**: `a665a45920422f9d417e4867efdc4fb8a04a1f3fff1fa07e998e86f7f7a27ae3`

#### SHA1
- **Full Name**: Secure Hash Algorithm 1
- **Output Size**: 160 bits (40 hexadecimal characters)  
- **Security**: Deprecated for security use (collision attacks possible)
- **Best For**:
  - Legacy system compatibility
  - Non-security applications requiring faster hashing than SHA256
  - Git repositories (though Git is migrating to SHA256)
- **Example Hash**: `356a192b7913b04c54574d18c28d46e6395428ab`

#### MD5
- **Full Name**: Message Digest Algorithm 5
- **Output Size**: 128 bits (32 hexadecimal characters)
- **Security**: Cryptographically broken (collision attacks are practical)
- **Best For**:
  - Legacy system compatibility
  - Basic file integrity verification (non-security contexts)
  - Performance-critical applications where security is not a concern
- **Example Hash**: `5d41402abc4b2a76b9719d911017c592`

#### CRC32
- **Full Name**: Cyclic Redundancy Check 32-bit
- **Output Size**: 32 bits (8 hexadecimal characters)
- **Security**: Not cryptographic, designed for error detection
- **Best For**:
  - Basic corruption detection
  - Network transmission verification
  - Performance-critical applications
  - Embedded systems with limited resources
- **Example Hash**: `414fa339`

### Algorithm Selection Guidelines

#### Choose SHA256 when:
- Security is important
- Long-term data integrity verification
- Compliance with security standards required
- Digital forensics or legal evidence handling
- Unknown threat model (default choice)

#### Choose SHA1 when:
- Working with legacy systems that require SHA1
- Need faster performance than SHA256 but more security than MD5
- Compatibility with existing SHA1-based workflows

#### Choose MD5 when:
- Working with legacy systems that specifically require MD5
- Basic integrity checking in trusted environments
- Performance is critical and security is not a concern
- Compatibility with existing MD5-based systems

#### Choose CRC32 when:
- Maximum performance is required
- Basic corruption detection is sufficient
- Working with embedded or resource-constrained systems
- Network transmission error detection

### Platform-Specific Command Mapping

The tool automatically detects your platform and uses the appropriate commands:

#### Linux Commands
```bash
MD5:    md5sum
SHA1:   sha1sum  
SHA256: sha256sum
CRC32:  cksum
```

#### macOS Commands
```bash
MD5:    md5
SHA1:   shasum -a 1
SHA256: shasum -a 256
CRC32:  cksum
```

### Performance Benchmarks

Approximate relative performance on modern hardware (your results may vary):

| Algorithm | Relative Speed | MB/s (typical) |
|-----------|----------------|----------------|
| CRC32     | 1.0x (fastest) | 500-1000 MB/s |
| MD5       | 0.8x           | 400-800 MB/s  |
| SHA1      | 0.6x           | 300-600 MB/s  |
| SHA256    | 0.4x           | 200-400 MB/s  |

*Note: Performance varies significantly based on CPU architecture, file size, and system load.*

## Exit Codes for Batch Operations

The Directory Checksum Manager provides detailed exit codes specifically designed for reliable batch operation integration and automation scripting:

| Code | Description | Batch Script Action |
|------|-------------|-------------------|
| **0** | Complete success - all operations completed without errors | Continue processing |
| **1** | Checksum mismatches detected during verification | Handle data corruption |
| **2** | Missing checksum files during verification | Handle incomplete verification |
| **3** | Invalid command-line arguments provided | Fix script parameters |
| **4** | Unsupported algorithm specified | Update algorithm selection |
| **5** | Required system commands missing | Install missing dependencies |
| **6** | File system errors (permission denied, disk full, I/O errors) | Handle system issues |
| **7** | Target directory does not exist or is inaccessible | Verify directory path |
| **8** | Partial success - some operations completed with recoverable errors | Review partial results |

### Exit Code Priority Logic

When multiple error conditions occur simultaneously, the exit code follows this priority order:
1. **Fatal errors** (codes 3-7) take precedence over operational errors
2. **Verification failures** (codes 1-2) take precedence among operational errors  
3. **Partial success** (code 8) is used when some operations succeed despite recoverable errors

### Batch Script Integration Examples

#### Basic Error Handling
```bash
#!/bin/bash
./checksum-manager.sh --check /backup/data
case $? in
    0) echo "✓ All checksums verified successfully" ;;
    1) echo "✗ Checksum mismatches detected - data corruption possible" ;;
    2) echo "⚠ Missing checksum files - verification incomplete" ;;
    *) echo "✗ Error occurred during verification" ;;
esac
```

#### Advanced Batch Processing
```bash
#!/bin/bash
DIRECTORIES=("/backup/data1" "/backup/data2" "/backup/data3")
FAILED_DIRS=()

for dir in "${DIRECTORIES[@]}"; do
    echo "Verifying: $dir"
    ./checksum-manager.sh --check --algorithm sha256 "$dir"
    exit_code=$?
    
    case $exit_code in
        0) echo "✓ $dir: Verification successful" ;;
        1) 
            echo "✗ $dir: Checksum mismatches detected"
            FAILED_DIRS+=("$dir")
            ;;
        2) 
            echo "⚠ $dir: Missing checksum files"
            FAILED_DIRS+=("$dir")
            ;;
        7) 
            echo "✗ $dir: Directory inaccessible"
            FAILED_DIRS+=("$dir")
            ;;
        *) 
            echo "✗ $dir: Unexpected error (code: $exit_code)"
            FAILED_DIRS+=("$dir")
            ;;
    esac
done

if [ ${#FAILED_DIRS[@]} -gt 0 ]; then
    echo "Failed directories: ${FAILED_DIRS[*]}"
    exit 1
else
    echo "All directories verified successfully"
    exit 0
fi
```

#### Automated Backup Verification
```bash
#!/bin/bash
# Daily backup verification script
BACKUP_ROOT="/backup/daily"
LOG_FILE="/var/log/backup-verification.log"

{
    echo "=== Backup Verification: $(date) ==="
    
    ./checksum-manager.sh --check --algorithm sha256 "$BACKUP_ROOT"
    exit_code=$?
    
    case $exit_code in
        0) 
            echo "SUCCESS: All backup files verified"
            # Send success notification
            ;;
        1|2) 
            echo "WARNING: Backup verification issues detected"
            # Send alert notification
            exit 1
            ;;
        *) 
            echo "ERROR: Backup verification failed"
            # Send critical alert
            exit 2
            ;;
    esac
    
} >> "$LOG_FILE" 2>&1
```

## File Structure

The tool creates algorithm-specific checksum files in each directory:

```
project/
├── file1.txt
├── file2.txt
├── checksums.sha256          # SHA256 checksums
├── checksums.md5             # MD5 checksums (if generated)
└── subdirectory/
    ├── file3.txt
    ├── checksums.sha256      # SHA256 checksums for subdirectory
    └── checksums.md5         # MD5 checksums for subdirectory
```

### Checksum File Format

```
# Generated by Directory Checksum Manager
# Algorithm: SHA256
# Date: 2024-12-24 10:30:45
a1b2c3d4e5f6...  file1.txt
f6e5d4c3b2a1...  file2.txt
```

## Development

### Requirements

- Bash 4.0+
- POSIX-compatible shell constructs for maximum portability
- Unix shell scripting framework compliance
- Property-based testing with minimum 100 iterations per test

### Testing

The project includes comprehensive testing with both unit tests and property-based tests. All testing uses the `/data/testdir` directory exclusively to ensure test isolation:

```bash
# Run all tests (requires bats-core testing framework)
bats tests/*.bats

# Run specific test categories
bats tests/test_checksum_generation_properties.bats
bats tests/test_verification_properties.bats
bats tests/test_command_line_parsing.bats

# Run property-based tests (minimum 100 iterations each)
bats tests/test_*_properties.bats
```

#### Test Categories
- **Property-based tests**: Validate universal correctness properties across randomized inputs
- **Unit tests**: Verify specific examples, edge cases, and error conditions
- **Integration tests**: Test cross-platform compatibility and end-to-end workflows
- **Compliance tests**: Validate shell framework standards and security practices

### Code Standards

The script follows Unix shell scripting framework standards:
- Error handling with `set -euo pipefail`
- Proper variable quoting throughout
- Comprehensive input validation
- Structured code with function documentation
- POSIX compatibility where required

## License and Copyright

### MIT License

Copyright (c) 2025 Andreas Huemmer

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

### Author Information

**Andreas Huemmer**  
Email: andreas.huemmer@adminsend.de  
Project: Directory Checksum Manager  
License: MIT License  
Year: 2025

## Contributing

We welcome contributions to the Directory Checksum Manager! Here's how you can help:

### Development Setup

1. **Fork and Clone**:
   ```bash
   git clone https://github.com/your-username/directory-checksum-manager.git
   cd directory-checksum-manager
   ```

2. **Install Development Dependencies**:
   ```bash
   # Install bats-core for testing (Ubuntu/Debian)
   sudo apt-get install bats
   
   # Or install via npm
   npm install -g bats
   
   # Or install via Homebrew (macOS)
   brew install bats-core
   ```

3. **Run Tests**:
   ```bash
   # Run all tests
   bats tests/*.bats
   
   # Run specific test categories
   bats tests/test_*_properties.bats
   ```

### Contribution Guidelines

#### Code Standards
- **Shell Framework Compliance**: Follow Unix shell scripting best practices
- **Error Handling**: Use `set -euo pipefail` and comprehensive error checking
- **Variable Quoting**: All variables must be properly quoted
- **Input Validation**: Validate all user inputs and file paths
- **Documentation**: Include inline comments and function documentation

#### Testing Requirements
- **Property-Based Tests**: Add property tests for new functionality (minimum 100 iterations)
- **Unit Tests**: Include unit tests for specific scenarios and edge cases
- **Test Isolation**: All tests must use `/data/testdir` directory exclusively
- **Cross-Platform**: Test on both Linux and macOS when possible

#### Submission Process
1. **Create Feature Branch**: `git checkout -b feature/your-feature-name`
2. **Follow Code Standards**: Ensure compliance with shell framework standards
3. **Add Tests**: Include comprehensive tests for new functionality
4. **Update Documentation**: Update README.md and inline documentation
5. **Test Thoroughly**: Run complete test suite before submission
6. **Submit Pull Request**: Include detailed description of changes

#### Areas for Contribution
- **New Hash Algorithms**: Add support for additional algorithms (Blake2, SHA3)
- **Performance Optimizations**: Improve processing speed for large directories
- **Platform Support**: Add support for additional Unix-like systems
- **Output Formats**: Add JSON, XML, or CSV output options
- **Integration Tools**: Create plugins for backup software or CI/CD systems

### Code Review Process

All contributions go through code review:
1. **Automated Testing**: All tests must pass
2. **Code Quality**: Shell framework compliance validation
3. **Security Review**: Input validation and error handling verification
4. **Documentation Review**: Ensure documentation is complete and accurate
5. **Performance Testing**: Verify no performance regressions

## Support and Community

### Getting Help

For questions, issues, or support:

- **Email**: andreas.huemmer@adminsend.de
- **GitHub Issues**: Create an issue for bugs or feature requests
- **Documentation**: Check this README and inline help (`--help`)

### Reporting Issues

When reporting issues, please include:
- **Operating System**: Version and distribution
- **Bash Version**: Output of `bash --version`
- **Command Used**: Complete command line that caused the issue
- **Error Message**: Complete error output
- **Directory Structure**: General description (if relevant)
- **Expected Behavior**: What you expected to happen
- **Actual Behavior**: What actually happened

### Feature Requests

We welcome feature requests! Please include:
- **Use Case**: Describe the problem you're trying to solve
- **Proposed Solution**: Your idea for how it should work
- **Alternatives**: Other approaches you've considered
- **Impact**: Who would benefit from this feature

### Community Guidelines

- **Be Respectful**: Treat all community members with respect
- **Be Constructive**: Provide helpful feedback and suggestions
- **Be Patient**: Maintainers volunteer their time
- **Be Thorough**: Provide complete information when reporting issues

## Acknowledgments

Special thanks to:
- The Bash community for shell scripting best practices
- The bats-core project for excellent testing framework
- Contributors and users who provide feedback and improvements

---

**Directory Checksum Manager** - Engineered by Andreas Huemmer  
Licensed under the MIT License - Copyright (c) 2025

## Changelog

### Version 1.0.0 (2025-12-24)
**Initial Release - Comprehensive Multi-Algorithm Checksum Management**

#### Core Features
- ✅ Multi-algorithm support: MD5, SHA1, SHA256 (default), CRC32
- ✅ Recursive directory tree processing with algorithm-specific checksum files
- ✅ Cross-platform compatibility (Linux, macOS) with automatic command detection
- ✅ Comprehensive statistics collection and reporting
- ✅ Batch operation support with detailed exit codes (0-8)

#### Command-Line Interface
- ✅ Intuitive command-line interface with comprehensive help
- ✅ Mutually exclusive operation modes (generate, check, renew, renewmissing)
- ✅ Multiple verbosity levels: normal, simple verbose (-v), detailed verbose (-vv)
- ✅ Algorithm selection with validation and platform compatibility checking

#### Advanced Features
- ✅ Selective checksum regeneration with `--renewmissing` flag
- ✅ Robust error handling with graceful degradation
- ✅ Shell framework compliance with security best practices
- ✅ Comprehensive input validation and sanitization
- ✅ Author and copyright header management with version tracking

#### Testing and Quality Assurance
- ✅ Property-based testing with minimum 100 iterations per test
- ✅ Unit testing for specific scenarios and edge cases
- ✅ Cross-platform testing on Linux and macOS
- ✅ Shell framework compliance validation
- ✅ Comprehensive test coverage using `/data/testdir` isolation

#### Documentation
- ✅ Comprehensive README with installation, usage, and examples
- ✅ Complete command-line option documentation
- ✅ Algorithm comparison and selection guidelines
- ✅ Batch operation integration examples
- ✅ MIT license and author information

## Troubleshooting

### Common Issues and Solutions

#### 1. "Command not found" Errors

**Problem**: Missing hash algorithm commands
```
Error: Required command 'sha256sum' not found for algorithm 'sha256'
```

**Solutions**:
- **Linux**: Install coreutils package
  ```bash
  # Ubuntu/Debian
  sudo apt-get install coreutils
  
  # CentOS/RHEL/Fedora  
  sudo yum install coreutils
  ```
- **macOS**: Install Xcode Command Line Tools
  ```bash
  xcode-select --install
  ```

#### 2. Permission Denied Errors

**Problem**: Cannot read files or write checksum files
```
Error: Permission denied accessing '/path/to/directory'
```

**Solutions**:
- Check directory permissions: `ls -la /path/to/directory`
- Run with appropriate permissions: `sudo ./checksum-manager.sh [OPTIONS] DIRECTORY`
- Ensure user has read access to target directory and write access to parent directory

#### 3. "Directory not found" Errors

**Problem**: Target directory doesn't exist
```
Error: Target directory '/path/to/directory' does not exist or is inaccessible
```

**Solutions**:
- Verify directory path: `ls -la /path/to/directory`
- Check for typos in directory path
- Ensure directory is mounted (for network drives)

#### 4. Algorithm Not Supported

**Problem**: Selected algorithm not available on platform
```
Error: Algorithm 'sha256' is not supported on this platform
```

**Solutions**:
- Check available algorithms: `./checksum-manager.sh --help`
- Install missing commands (see issue #1)
- Use alternative algorithm: `--algorithm md5` or `--algorithm crc`

#### 5. Checksum Verification Failures

**Problem**: Files show as modified when they haven't changed
```
Checksum mismatch: file.txt
  Expected: a1b2c3d4...
  Actual:   f6e5d4c3...
```

**Possible Causes and Solutions**:
- **File actually modified**: Check file modification time with `stat file.txt`
- **Different algorithm used**: Ensure same algorithm for generation and verification
- **Checksum file corruption**: Regenerate checksums with `--renew` flag
- **Line ending issues**: Check for CRLF/LF conversion on cross-platform systems

#### 6. Performance Issues

**Problem**: Very slow processing on large directories

**Solutions**:
- Use faster algorithm: `--algorithm crc` or `--algorithm md5`
- Check disk I/O: `iostat -x 1` (Linux) or `iostat 1` (macOS)
- Verify sufficient free disk space: `df -h`
- Consider processing subdirectories separately

#### 7. Memory or Disk Space Issues

**Problem**: Script fails with disk space errors
```
Error: No space left on device
```

**Solutions**:
- Check available disk space: `df -h`
- Clean up temporary files: `rm -rf /tmp/checksum-*`
- Process smaller directory subsets
- Use external storage for checksum files

#### 8. Shell Compatibility Issues

**Problem**: Script fails with syntax errors on older systems

**Solutions**:
- Check Bash version: `bash --version`
- Use explicit Bash invocation: `bash checksum-manager.sh [OPTIONS] DIRECTORY`
- Update Bash if possible
- Check for POSIX compatibility mode

### Debug Mode

Enable detailed debugging output:

```bash
# Enable Bash debug mode
bash -x checksum-manager.sh [OPTIONS] DIRECTORY

# Enable detailed verbose output
./checksum-manager.sh -vv [OPTIONS] DIRECTORY
```

### Getting Help

If you encounter issues not covered here:

1. **Check the exit code**: The script provides detailed exit codes (0-8) that indicate the specific type of error
2. **Enable verbose mode**: Use `-vv` for detailed processing information
3. **Check system requirements**: Verify all prerequisites are met
4. **Review error messages**: The script provides specific error descriptions
5. **Contact support**: Email andreas.huemmer@adminsend.de with:
   - Operating system and version
   - Bash version (`bash --version`)
   - Complete error message
   - Command used and directory structure (if relevant)

### Performance Optimization Tips

- **Choose appropriate algorithm**: Use CRC32 for speed, SHA256 for security
- **Use selective updates**: `--renewmissing` only processes changed files
- **Process in batches**: Handle very large directories in smaller chunks
- **Monitor system resources**: Check CPU, memory, and disk I/O during processing
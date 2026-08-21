# MEMEFS: Multimedia Embedded Memory Encapsulation File System

MEMEFS is a custom, lightweight FAT-like user-space filesystem implemented in C using **FUSE 3** (Filesystem in Userspace). It manages a fixed-size 128 KB disk image with superblock redundancy, 8.3 filename conventions, Big-Endian multi-byte encoding, and BCD timestamps.

---

## Table of Contents

- [Overview](#overview)
- [Disk Layout and Architecture](#disk-layout-and-architecture)
- [Features](#features)
- [Project Structure](#project-structure)
- [Prerequisites](#prerequisites)
- [Building the Project](#building-the-project)
- [Usage Guide](#usage-guide)
  - [1. Creating a Filesystem Image](#1-creating-a-filesystem-image)
  - [2. Mounting the Filesystem](#2-mounting-the-filesystem)
  - [3. Interacting with the Filesystem](#3-interacting-with-the-filesystem)
  - [4. Unmounting](#4-unmounting)
- [Complete Testing Workflow](#complete-testing-workflow)
- [Clean Up](#clean-up)

---

## Overview

MEMEFS provides a virtual filesystem stored inside a flat binary disk image. It consists of two main programs:

1. **`mkmemefs`**: Formats a raw 128 KB disk image, initializes the superblock, directory tables, FAT tables, and writes a default sample file (`HELLO.TXT`).
2. **`memefs`**: Mounts the MEMEFS disk image to a mount directory using FUSE 3, allowing standard UNIX file commands (`ls`, `cat`, `echo`, `cp`, `rm`, `truncate`) to operate on the virtual disk.

---

## Disk Layout and Architecture

The filesystem operates on a 128 KB virtual disk composed of **256 blocks** of **512 bytes** each:

| Block Range | Description | Details |
| :--- | :--- | :--- |
| **Block 0** | Backup Superblock | Redundant copy of the primary superblock |
| **Blocks 1 – 220** | User Data Blocks | Data storage for files (220 blocks total) |
| **Blocks 221 – 238** | Reserved | Unused space |
| **Block 239** | Backup FAT | Redundant copy of the File Allocation Table |
| **Blocks 240 – 252** | Reserved | Unused space |
| **Block 253** | Directory Start | Directory entries table (32 bytes per entry) |
| **Block 254** | Main FAT | Primary File Allocation Table |
| **Block 255** | Primary Superblock | Master filesystem metadata and volume info |

### Technical Specifications
- **Block Size**: 512 bytes
- **Total Disk Size**: 128 KB (256 blocks × 512 bytes)
- **Endianness**: Big-Endian byte order for multi-byte values (`htons`/`htonl` & `ntohs`/`ntohl`)
- **Filenames**: 8.3 uppercase format (8 characters name + 3 characters extension)
- **Allowed Filename Characters**: Alphanumeric and special characters (`^`, `~`, `_`, `=`, `|`)
- **Timestamps**: Binary-Coded Decimal (BCD) format (Century, Year, Month, Day, Hour, Minute, Second)

---

## Features

### Read-Only Operations
- `getattr`: Retrieve file and directory metadata (size, permissions, timestamps).
- `readdir`: List directory entries.
- `open`: Verify file existence and access permissions.
- `read`: Read file contents by traversing FAT block chains.

### Read-Write Operations
- `create`: Allocate a directory entry and initial block to create new files.
- `write`: Append or overwrite file data, allocating additional blocks via FAT chaining as needed.
- `truncate`: Expand (zero-fill) or shrink files, freeing deallocated blocks back to the FAT.
- `unlink`: Delete files, clear directory entries, and free allocated FAT blocks.
- `utimens`: Update file modification and access timestamps.

---

## Project Structure

```text
MEMEFS/
├── .gitignore          # Git ignore rules for binaries and test images
├── Makefile            # Root build automation for mkmemefs and memefs
├── README.md           # Project documentation and specifications
└── src/
    ├── memefs.c        # FUSE3 filesystem driver and operations
    └── mkmemefs.c      # Disk image formatting and initialization tool
```

---

## Prerequisites

MEMEFS requires a Linux environment (or WSL2 on Windows) with FUSE 3 and standard build tools installed.

### Installing Dependencies (Ubuntu / Debian)

```bash
sudo apt-get update
sudo apt-get install -y gcc make pkg-config fuse3 libfuse3-dev
```

---

## Building the Project

Compile the executables from the repository root:

```bash
make
```

This compiles both targets into the root folder:
- `./mkmemefs` — Disk image generator
- `./memefs` — FUSE 3 filesystem daemon

---

## Usage Guide

### 1. Creating a Filesystem Image

Create a new formatted MEMEFS image file (e.g., `test.img`):

```bash
./mkmemefs test.img
```

This generates a 128 KB image pre-populated with a sample file: `HELLO.TXT`.

### 2. Mounting the Filesystem

Create a mount directory and mount the disk image:

```bash
# Create mount directory
mkdir -p test_mount

# Mount in foreground with debug output (recommended for development/testing):
./memefs -f -d test.img test_mount

# Or mount in background:
./memefs test.img test_mount
```

> **Note:** FUSE options (like `-f` and `-d`) must precede the `<image>` and `<mountpoint>` arguments.

### 3. Interacting with the Filesystem

While mounted, run standard filesystem commands against the mount point:

```bash
# List files and view permissions
ls -la test_mount

# Read existing sample file
cat test_mount/HELLO.TXT

# Create a new file (8.3 uppercase format)
echo "Writing data to MEMEFS" > test_mount/DATA.TXT

# Append content to a file
echo "Appending a second line" >> test_mount/DATA.TXT

# Read back new file
cat test_mount/DATA.TXT

# Truncate file size
truncate -s 10 test_mount/DATA.TXT

# Delete a file
rm test_mount/HELLO.TXT
```

### 4. Unmounting

When finished, unmount the filesystem:

```bash
fusermount3 -u test_mount
# Alternatively:
# fusermount -u test_mount
```

---

## Complete Testing Workflow

```bash
# 1. Build the executables
make

# 2. Create a clean test image
./mkmemefs test.img

# 3. Create the mount directory
mkdir -p test_mount

# 4. Mount the filesystem
./memefs -f -d test.img test_mount &
FUSE_PID=$!

# Allow a moment for mount initialization
sleep 1

# 5. Verify sample file
ls -la test_mount
cat test_mount/HELLO.TXT

# 6. Test write and read
echo "Hello World" > test_mount/TEST.TXT
cat test_mount/TEST.TXT

# 7. Test file removal
rm test_mount/TEST.TXT

# 8. Unmount
fusermount3 -u test_mount
```

---

## Clean Up

To remove compiled binaries, disk images, and temporary test directories:

```bash
make clean
```

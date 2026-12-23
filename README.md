# virt-pack
virt-pack is a tool that uses [bear](https://github.com/rizsotto/Bear) to intercept your build commands, and detects missing system libraries (via `pkg-config`) and installs them using your system's package manager. It's especially useful for C/C++ projects with messy dependencies.

**Note:** This tool only supports dependencies using pkg-config.

## Supported systems
virt-pack works with the apt and xbps package managers.

| System | Status |
|---|---|
| Ubuntu 24.04 | Tested |
| Other Ubuntu versions, Debian, Linux Mint and other apt systems | Should work, not tested yet |
| Void Linux | Tested with the real xbps tools and a small test repository, not yet on a full Void system |
| Fedora, Arch, openSUSE, Alpine | Not supported yet |

## Installation
First install the tools that virt-pack needs.

Ubuntu and Debian:
```
sudo apt update
sudo apt install git gcc make pkg-config bear jq fzf apt-file
```

Void Linux:
```
sudo xbps-install -S git gcc make pkg-config Bear jq fzf xtools
```

Then build and install virt-pack:
```
git clone https://github.com/mdgspace/virt-pack
cd virt-pack
sudo make install
```
To install it somewhere other than `/usr/local`, run `make clean` and pass `PREFIX`, for example `sudo make install PREFIX=/opt/virt-pack`.

The first run downloads an index of all packages. On Ubuntu this is about 250 MB.

## How to use
Move into your project folder and run your build command through virt-pack:
```
virt-pack -- build_command
```
For example `virt-pack -- make` or `virt-pack -- cmake -B build`.

virt-pack runs the build, sees which libraries it asks pkg-config for, and installs the packages that provide them. If the build failed, it runs the build again with the new libraries, until the build works or there is nothing left to install. If more than one package provides a library, you choose one from a list.

If the project is already built, clean it first. Otherwise the build does not call pkg-config and virt-pack has nothing to look at.

To see what was installed for a project, run this in its folder:
```
virt-pack --info
```

To remove the installed packages when you don't need them anymore, run this in the same folder:
```
virt-pack --remove
```
This only removes packages that virt-pack installed and that nothing else needs. The libraries that you had before stay.

For more options pass `--help`.

## Example

Here's a minimal Makefile that virt-pack can work with:
```
CC = gcc
TARGET = virt-pack-test

# Replace this with the libraries you want to use
LIB_NAME = <library-name>
PKG := pkg-config --cflags --libs $(LIB_NAME)

all: $(TARGET)

$(TARGET): main.c
	$(CC) main.c -o $(TARGET) $(shell $(PKG))

clean:
	rm -f $(TARGET)
```
See [test-make](test-make) and [test-cmake](test-cmake) for sample projects.

## Contributing
Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first, and follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## License
virt-pack is released into the public domain under the Unlicense. See [LICENSE](LICENSE).

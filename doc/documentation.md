# Structure
The program has two parts. The main program in `src` parses the arguments and runs the steps. The scripts in `scripts` do the work for each package manager.

| File | Job |
|---|---|
| `src/main.c` | Parses arguments and finds the package manager |
| `src/make.c` | Runs the build and the installer, and repeats while a failed build makes progress |
| `scripts/bear-intercept.sh` | Runs the build under bear and lists the libraries it asked for |
| `scripts/pkgconfig-libs.jq` | Reads the events file of Bear 3 or Bear 4 |
| `scripts/common.sh` | Helpers shared by all package managers |
| `scripts/<name>-install.sh`, `-uninstall.sh`, `-info.sh` | Scripts for one package manager |

# Adding a package manager
1. Add its command and short name to `pkgmgr_bins` and `pkgmgr_names` in `src/main.c`.
2. Add `<name>-install.sh`, `<name>-uninstall.sh` and `<name>-info.sh`.
3. In the install script, define `find_packages`, which prints every package that provides the `.pc` file of a library. Then call `resolve_libs` from `common.sh`. It fills `PKGS` with the packages to install.
4. Create an empty package that depends on `PKGS`, install it, and end with `finish`.

The exit codes of the install script are listed at the top of `common.sh`. The apt and xbps scripts are good examples.

# Files it keeps
virt-pack keeps its data in `~/.local/share/virt-pack`. On apt systems, `apt-installed` lists the packages it has installed. `virt-pack --remove` uses that list, so that it leaves other packages alone.

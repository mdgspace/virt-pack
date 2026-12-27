#ifndef COMMANDS_H
#define COMMANDS_H

#define SCRIPTDIR PREFIX "/share/virt-pack/scripts"

/* Exit codes of the install scripts, see scripts/common.sh */
#define INSTALL_NOTHING_NEW 10
#define INSTALL_SOME_MISSING 11

int handle_make(char *argv[], const char *pkgmgr);
int handle_remove(const char *pkgmgr);
int info_package(const char *pkgmgr);

#endif

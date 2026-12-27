#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <getopt.h>

#include "commands.h"

static const char *pkgmgr_bins[] = { "apt", "xbps-install" };
static const char *pkgmgr_names[] = { "apt", "xbps" };

static const char *get_pkgmgr(void) {
    const char *path = getenv("PATH");
    if (!path) return NULL;

    char *p = strdup(path);
    char *dir = strtok(p, ":");
    while (dir) {
        char buf[1024];
        for (size_t i = 0; i < sizeof(pkgmgr_bins)/sizeof(pkgmgr_bins[0]); i++) {
            snprintf(buf, sizeof(buf), "%s/%s", dir, pkgmgr_bins[i]);
            if (access(buf, X_OK) == 0) {
                free(p);
                return pkgmgr_names[i];
            }
        }
        dir = strtok(NULL, ":");
    }
    free(p);
    return NULL;
}

static void print_help(void)
{
    const char *help_text =
        "\n"
        "Usage:\n"
        "   virt-pack -- build_command\n"
        "   virt-pack --remove\n"
        "   virt-pack --show-pkgmgr\n"
        "   virt-pack --info\n"
        "   virt-pack --version\n"
        "   virt-pack --help\n";
    fputs(help_text, stderr);
}

static void print_version(void) {
    fputs("virt-pack version 1.0.0\n", stderr);
}

/* Return the package manager, or exit if this system is not supported. */
static const char *require_pkgmgr(void) {
    const char *pkgmgr = get_pkgmgr();
    if (!pkgmgr) {
        fprintf(stderr, "[ERROR] This system is not supported. virt-pack needs apt or xbps.\n");
        exit(1);
    }
    return pkgmgr;
}

int main(int argc, char *argv[]) {
    if (!getenv("HOME")) {
        fprintf(stderr, "[ERROR] HOME not set.\n");
        return 1;
    }

    static struct option longopts[]={
        {"help",no_argument,NULL,'h'},
        {"version",no_argument,NULL,'v'},
        {"show-pkgmgr",no_argument,NULL,'s'},
        {"remove",no_argument,NULL,'r'},
        {"info",no_argument,NULL,'i'},
        {0,0,0,0}
    };

    // everything after "--" is the build command
    int sep_index=argc;
    for(int i=1;i<argc;i++){
        if(strcmp(argv[i],"--")==0){
            sep_index=i;
            break;
        }
    }

    int option;
    while((option=getopt_long(sep_index,argv,"hvsri",longopts,NULL))!=-1){
        switch (option){
            case 'h':
                print_help();
                return 0;
            case 'v':
                print_version();
                return 0;
            case 'r':
                return handle_remove(require_pkgmgr());
            case 's':
                puts(require_pkgmgr());
                return 0;
            case 'i':
                return info_package(require_pkgmgr());
            default:
                print_help();
                return 1;
        }
    }

    // no build command, or words before the "--"
    if(sep_index+1>=argc||optind<sep_index){
        print_help();
        return 1;
    }
    return handle_make(&argv[sep_index+1], require_pkgmgr());
}

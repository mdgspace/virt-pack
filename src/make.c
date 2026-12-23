#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/types.h>
#include <sys/wait.h>

#include "commands.h"

/* Run a program without a shell, so that arguments arrive unchanged. */
static int run(char *const argv[])
{
    fflush(NULL);
    pid_t pid = fork();
    if (pid < 0) {
        perror("[ERROR] fork");
        return 1;
    }
    if (pid == 0) {
        execvp(argv[0], argv);
        fprintf(stderr, "[ERROR] Could not run ");
        perror(argv[0]);
        _exit(127);
    }

    int status;
    if (waitpid(pid, &status, 0) < 0) {
        perror("[ERROR] waitpid");
        return 1;
    }
    return WIFEXITED(status) ? WEXITSTATUS(status) : 128 + WTERMSIG(status);
}

static int run_script(const char *pkgmgr, const char *action)
{
    char path[1024];
    snprintf(path, sizeof(path), SCRIPTDIR "/%s-%s.sh", pkgmgr, action);
    char *argv[] = { path, NULL };
    return run(argv);
}

/* Build, install what is missing, and repeat while a failed build makes progress. */
static int build_and_install(char *intercept[], const char *list, const char *pkgmgr)
{
    for (;;) {
        int build = run(intercept);
        if (access(list, F_OK) != 0)
            return build ? build : 1;

        int install = run_script(pkgmgr, "install");
        if (install == INSTALL_NOTHING_NEW) {
            if (build != 0)
                fprintf(stderr, "[ERROR] The build failed, but not because of a library that virt-pack can install.\n");
            return build;
        }
        if (install != 0 && install != INSTALL_SOME_MISSING)
            return install;
        if (build == 0)
            return install == 0 ? 0 : 1;

        printf("\nThe build had failed. Running it again with the new libraries.\n");
    }
}

int handle_make(char *argv[], const char *pkgmgr)
{
    int argc = 0;
    while (argv[argc])
        argc++;

    char dir[] = "/tmp/virt-pack.XXXXXX";
    if (!mkdtemp(dir)) {
        perror("[ERROR] Could not create a temporary folder");
        return 1;
    }
    setenv("VIRT_PACK_TMP", dir, 1);

    char list[sizeof(dir) + 16];
    snprintf(list, sizeof(list), "%s/packages.txt", dir);

    int ret = 1;
    char **intercept = calloc(argc + 2, sizeof(char *));
    if (intercept) {
        intercept[0] = SCRIPTDIR "/bear-intercept.sh";
        memcpy(&intercept[1], argv, argc * sizeof(char *));
        ret = build_and_install(intercept, list, pkgmgr);
        free(intercept);
    }

    char *cleanup[] = { "rm", "-rf", dir, NULL };
    run(cleanup);
    return ret;
}

int handle_remove(const char *pkgmgr)
{
    return run_script(pkgmgr, "uninstall");
}

int info_package(const char *pkgmgr)
{
    return run_script(pkgmgr, "info");
}

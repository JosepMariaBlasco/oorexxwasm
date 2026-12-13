// longdir.c: opendir()/readdir() of nested directories longer than 260
// characters, built with emcc -sNODERAWFS, run under Node on Windows.
#include <dirent.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

static void list(const char *dir)
{
    DIR *d = opendir(dir);
    if (d == NULL) { printf("  opendir: %s\n", strerror(errno)); return; }
    int n = 0;
    errno = 0;
    struct dirent *e;
    while ((e = readdir(d)) != NULL) n++;
    printf("  entries %d%s%s\n", n, errno ? " errno " : "", errno ? strerror(errno) : "");
    closedir(d);
}

int main(int argc, char **argv)
{
    char dir[8192];
    snprintf(dir, sizeof dir, "%s", argc > 1 ? argv[1] : ".");
    const char *part = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz";
    for (int n = 1; n <= 7; n++)
    {
        strcat(dir, "\\");
        strcat(dir, part);
        int rc = mkdir(dir, 0777);
        printf("length %zu mkdir %d%s%s\n", strlen(dir), rc, rc ? " " : "", rc ? strerror(errno) : "");
    }
    // list each level, from the base's child down
    char path[8192];
    snprintf(path, sizeof path, "%s", argc > 1 ? argv[1] : ".");
    for (int n = 1; n <= 7; n++)
    {
        strcat(path, "\\");
        strcat(path, part);
        printf("list length %zu\n", strlen(path));
        list(path);
    }
    return 0;
}

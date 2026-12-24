/* Test helper: run a command in a new network namespace.
 * Build with the SDK's musl gcc: -static -Os -o /w/out/tools/newns */
#define _GNU_SOURCE
#include <sched.h>
#include <stdio.h>
#include <unistd.h>
int main(int c, char **v)
{
	(void)c;
	if (unshare(CLONE_NEWNET)) { perror("unshare"); return 1; }
	execvp(v[1], v + 1);
	return 1;
}

#include <stdio.h>
#include <unistd.h>

extern "C" const char *hxRunLibrary();

int main(void)
{
    const char *error = hxRunLibrary();
    if (error) printf("hxcpp error: %s\n", error);
    sleep(10);
    return 0;
}

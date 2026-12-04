#include <stddef.h>
#include <stdint.h>

int is_null(const char *s)
{
    return s == NULL;
}

void fill_but_four(char *buf, size_t size)
{
    for (size_t i = 0; i + 4 < size; i++)
        buf[i] = 'x';
}

int skip_spaces(const char *s, char **end)
{
    int n = 0;
    while (s[n] == ' ')
        n++;
    if (end)
        *end = (char *)s + n;
    return n;
}

int32_t add32(int32_t a, int32_t b)
{
    return (int32_t)((uint32_t)a + (uint32_t)b);
}

unsigned sub_u(unsigned a, unsigned b)
{
    return a - b;
}

int negative(char c)
{
    return c < 0;
}

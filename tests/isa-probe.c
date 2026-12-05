#include <stdio.h>
#include <tmmintrin.h>

#if !defined(__SSSE3__) || defined(__SSE4_1__) || defined(__SSE4_2__) || \
    defined(__POPCNT__) || defined(__AVX__)
#error "Expected an SSSE3 target without SSE4, POPCNT, or AVX"
#endif

int main(int argc, char **argv)
{
    if (argc != 2 || argv[1][0] == '\0') {
        fputs("Usage: isa-probe CHARACTER\n", stderr);
        return 2;
    }

    const int input = (unsigned char)argv[1][0];
    const __m128i values = _mm_set_epi8(0, 0, 0, 0, 0, 0, 0, 0,
                                       0, 0, 0, 0, 0, 0, 0, input);
    const __m128i mask = _mm_set1_epi8((char)(input & 15));
    const __m128i shuffled = _mm_shuffle_epi8(values, mask);
    const int output = _mm_cvtsi128_si32(shuffled) & 255;

    if (output != ((input & 15) == 0 ? input : 0)) {
        return 1;
    }

    puts("SSSE3 probe passed");
    return 0;
}

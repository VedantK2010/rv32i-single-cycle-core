// demo.c - a small C program that runs on the RV32I core.
//
// It uses function calls (including recursion), loops, arrays, strings,
// global variables, multiply and divide (RV32I has no multiply/divide
// instructions: gcc calls helper functions from libgcc that use shifts and
// adds), and a switch statement. Each result is printed and checked.
// main() returns 0 if every check passed, otherwise the number of the
// first failing check (the testbench shows it as the exit code).

// ---- printing ---------------------------------------------------------
// The testbench treats a byte stored to address 0xFFFFFFF8 as "print this
// character". That address is outside the RAM, so the store does not change
// memory ("memory-mapped I/O": a device that looks like a memory address).
#define CONSOLE (*(volatile unsigned char *)0xFFFFFFF8u)

static void print_char(char c) { CONSOLE = (unsigned char)c; }

static void print(const char *s)
{
    while (*s)
        print_char(*s++);
}

static void print_int(int value)
{
    char digits[12];
    int n = 0;
    unsigned v = (unsigned)value;

    if (value < 0) {
        print_char('-');
        v = 0u - v;
    }
    do {                        // uses % and /, i.e. libgcc's divide helpers
        digits[n++] = (char)('0' + v % 10u);
        v /= 10u;
    } while (v != 0u);
    while (n > 0)
        print_char(digits[--n]);
}

// ---- the things we test ----------------------------------------------
// Inputs are read from "volatile" variables so the compiler cannot work
// the answers out in advance: the CPU really has to compute them.
volatile int input_n = 10;
volatile int input_a = 1000;
volatile int input_b = 7;

int numbers[8] = { 5, -3, 12, 0, 7, -8, 1, 42 };   // initialised global (.data)
int squares[8];                                     // zero-filled global (.bss)
char word[] = "RISC-V";

static int fib(int n)                   // recursion: many nested calls
{
    if (n < 2)
        return n;
    return fib(n - 1) + fib(n - 2);
}

static int factorial(int n)             // loop with multiply
{
    int result = 1;
    for (int i = 2; i <= n; i++)
        result *= i;
    return result;
}

static void bubble_sort(int *a, int len)  // nested loops over an array
{
    for (int i = 0; i < len - 1; i++)
        for (int j = 0; j < len - 1 - i; j++)
            if (a[j] > a[j + 1]) {
                int t = a[j];
                a[j] = a[j + 1];
                a[j + 1] = t;
            }
}

static int string_length(const char *s)
{
    int n = 0;
    while (s[n] != '\0')
        n++;
    return n;
}

static void reverse(char *s)            // byte loads and stores
{
    int i = 0, j = string_length(s) - 1;
    while (i < j) {
        char t = s[i];
        s[i++] = s[j];
        s[j--] = t;
    }
}

static int same_string(const char *a, const char *b)
{
    while (*a && *a == *b) {
        a++;
        b++;
    }
    return *a == *b;
}

static const char *day_name(int d)      // switch statement
{
    switch (d) {
    case 0: return "Mon";
    case 1: return "Tue";
    case 2: return "Wed";
    case 3: return "Thu";
    case 4: return "Fri";
    case 5: return "Sat";
    case 6: return "Sun";
    default: return "???";
    }
}

// ---- checking ---------------------------------------------------------
static int first_failure = 0;

static void check(int number, const char *what, int got, int expected)
{
    print(what);
    print(" = ");
    print_int(got);
    if (got == expected) {
        print("  ok\n");
    } else {
        print("  WRONG, expected ");
        print_int(expected);
        print("\n");
        if (first_failure == 0)
            first_failure = number;
    }
}

int main(void)
{
    int n = input_n;

    print("Hello from the RV32I single-cycle core!\n");

    check(1, "fib(10)", fib(n), 55);
    check(2, "10!", factorial(n), 3628800);
    check(3, "1000 / 7", input_a / input_b, 142);
    check(4, "1000 % 7", input_a % input_b, 6);
    check(5, "-1000 / 7", -input_a / input_b, -142);

    bubble_sort(numbers, 8);
    print("sorted:");
    for (int i = 0; i < 8; i++) {
        print_char(' ');
        print_int(numbers[i]);
    }
    print("\n");
    int sorted = 1;
    for (int i = 0; i < 7; i++)
        if (numbers[i] > numbers[i + 1])
            sorted = 0;
    check(6, "array is sorted", sorted, 1);
    check(7, "smallest", numbers[0], -8);
    check(8, "largest", numbers[7], 42);

    int sum = 0;
    for (int i = 0; i < 8; i++) {
        squares[i] = numbers[i] * numbers[i];
        sum += squares[i];
    }
    check(9, "sum of squares", sum, 2056);

    check(10, "strlen(\"RISC-V\")", string_length(word), 6);
    reverse(word);
    print("reversed: ");
    print(word);
    print("\n");
    check(11, "reversed ok", same_string(word, "V-CSIR"), 1);

    check(12, "day 4 is Fri", same_string(day_name(n - 6), "Fri"), 1);

    if (first_failure == 0)
        print("All checks passed.\n");
    return first_failure;
}

/* Bit-for-bit comparison of libm.mojo (loaded from build/libm_mojo.so, `mojo_` exports)
   against the system libm, called through function pointers so that GCC cannot fold or
   inline anything (built with -O1 -fno-builtin -ffp-contract=off).

   Use: build/test_libm [function ...]
   Prints one line per function: inputs tested, mismatches, and the first mismatches.  */

#define _GNU_SOURCE
#include <dlfcn.h>
#include <float.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef double (*fn1) (double);
typedef double (*fn2) (double, double);
typedef double (*fn3) (double, double, double);

static void *mlib;
static long total_tests, total_bad;
static int nsel;
static char **sel;

static void *
msym (const char *name)
{
  void *p = dlsym (mlib, name);
  if (p == NULL)
    {
      fprintf (stderr, "missing export %s\n", name);
      exit (2);
    }
  return p;
}

static int
selected (const char *name)
{
  if (nsel == 0)
    return 1;
  for (int i = 0; i < nsel; i++)
    if (strcmp (sel[i], name) == 0)
      return 1;
  return 0;
}

/* ---- random numbers (xorshift64*, fixed seed per function) ---- */
static uint64_t rs;
static void
seed (const char *name)
{
  rs = 0x9E3779B97F4A7C15ULL;
  for (const char *p = name; *p; p++)
    rs = (rs ^ (unsigned char) *p) * 0x100000001B3ULL;
  if (rs == 0)
    rs = 1;
}
static uint64_t
rnd (void)
{
  rs ^= rs >> 12;
  rs ^= rs << 25;
  rs ^= rs >> 27;
  return rs * 2685821657736338717ULL;
}
static double
D (uint64_t u)
{
  double d;
  memcpy (&d, &u, 8);
  return d;
}
static uint64_t
U (double d)
{
  uint64_t u;
  memcpy (&u, &d, 8);
  return u;
}
static double
unif01 (void)
{
  return (rnd () >> 11) * 0x1p-53;
}

/* Input domains.  */
enum { LOG, LOGPOS, UNI, INTS, HALFINTS, BITS, PIMULT };
struct dom
{
  int kind;
  double a, b; /* LOG/LOGPOS: biased exponent range; UNI: [a, b); INTS: [a, b].  */
};

static double
gen (const struct dom *d)
{
  switch (d->kind)
    {
    case LOG:
    case LOGPOS:
      {
	uint64_t lo = (uint64_t) d->a, hi = (uint64_t) d->b;
	uint64_t e = lo + rnd () % (hi - lo + 1);
	uint64_t m = rnd () & 0xFFFFFFFFFFFFFULL;
	uint64_t s = d->kind == LOG ? (rnd () & 0x8000000000000000ULL) : 0;
	return D (s | (e << 52) | m);
      }
    case UNI:
      return d->a + (d->b - d->a) * unif01 ();
    case INTS:
      return floor (d->a + (d->b - d->a + 1) * unif01 ());
    case HALFINTS:
      return floor (d->a + (d->b - d->a + 1) * unif01 ()) + 0.5;
    case PIMULT:
      {
	/* k * pi/2 (k in [a, b]) moved by up to 8 ulps either way.  */
	double k = floor (d->a + (d->b - d->a + 1) * unif01 ());
	double x = k * 1.5707963267948966;
	int n = (int) (rnd () % 17) - 8;
	for (; n > 0; n--)
	  x = nextafter (x, INFINITY);
	for (; n < 0; n++)
	  x = nextafter (x, -INFINITY);
	return x;
      }
    default:
      return D (rnd ());
    }
}

/* Every finite double, log-uniform over the biased exponent 0..2046 (0 = subnormals).  */
#define ALL_LOG {LOG, 0, 2046}
#define EP_RANGE {UNI, -100, 1000}

/* ---- edge cases common to all functions ---- */
static double common_edges[8192];
static int ncommon;

static void
add_common (double x)
{
  common_edges[ncommon++] = x;
  common_edges[ncommon++] = -x;
}

static void
init_common (void)
{
  static const uint64_t bits[] = {
    0, 1, 2, 3, 0x000FFFFFFFFFFFFFULL, 0x0008000000000000ULL, 0x0010000000000000ULL,
    0x0010000000000001ULL, 0x7FEFFFFFFFFFFFFFULL, 0x7FF0000000000000ULL,
    0x7FF8000000000000ULL, 0x7FF8000000000123ULL, 0x7FFFFFFFFFFFFFFFULL,
    0x7FF0000000000001ULL, 0x7FF4000000000000ULL, 0x7FF0000000000ABCULL,
  };
  for (unsigned i = 0; i < sizeof bits / sizeof bits[0]; i++)
    add_common (D (bits[i]));
  for (int k = -1074; k <= 1023; k += 1)
    add_common (ldexp (1.0, k));
  for (int k = 0; k <= 40; k++)
    {
      add_common (k);
      add_common (k + 0.5);
    }
  static const double misc[] = {
    0.1, 0.2, 0.3, 0.75, 1.5, 2.5, 1e-300, 1e300, 1e-10, 1e10, 1e100, 1e-100, 1e22, 1e23,
    3.141592653589793, 1.5707963267948966, 0.7853981633974483, 2.718281828459045,
    0.6931471805599453, 2.302585092994046, 709.782712893384, 745.1332191019411,
    -708.3964185322641, 4503599627370496.0, 4503599627370495.5, 9007199254740992.0,
    9007199254740993.0, 9.223372036854775807e18, 1.8446744073709552e19, 0.49999999999999994,
  };
  for (unsigned i = 0; i < sizeof misc / sizeof misc[0]; i++)
    add_common (misc[i]);
}

/* ---- mismatch reporting ---- */
static long nbad;
static long ntests;
static void
bad1 (const char *name, double x, uint64_t want, uint64_t got)
{
  if (nbad < 6)
    printf ("  MISMATCH %s(%a [%016lx]): libm %016lx mojo %016lx\n", name, x,
	    (unsigned long) U (x), (unsigned long) want, (unsigned long) got);
  nbad++;
}
static void
bad2 (const char *name, double x, double y, uint64_t want, uint64_t got)
{
  if (nbad < 6)
    printf ("  MISMATCH %s(%a [%016lx], %a [%016lx]): libm %016lx mojo %016lx\n", name, x,
	    (unsigned long) U (x), y, (unsigned long) U (y), (unsigned long) want,
	    (unsigned long) got);
  nbad++;
}
static void
start (const char *name)
{
  seed (name);
  nbad = 0;
  ntests = 0;
}
static void
finish (const char *name)
{
  printf ("%-10s tested %10ld  mismatches %ld\n", name, ntests, nbad);
  fflush (stdout);
  total_tests += ntests;
  total_bad += nbad;
}

/* ---- one-argument double functions ---- */
static fn1 c1_sys, c1_moj;
static const char *c1_name;
static void
check1 (double x)
{
  uint64_t want = U (c1_sys (x)), got = U (c1_moj (x));
  ntests++;
  if (want != got)
    bad1 (c1_name, x, want, got);
}

static void
check1_nb (double x)
{
  check1 (x);
  if (isfinite (x))
    {
      double u = x, d = x;
      for (int k = 0; k < 3; k++)
	{
	  u = nextafter (u, INFINITY);
	  d = nextafter (d, -INFINITY);
	  check1 (u);
	  check1 (d);
	}
    }
}

static void
test1 (const char *name, fn1 sys, const double *edges, int nedges, const struct dom *doms,
       int ndoms, long nper)
{
  char sym[64];
  if (!selected (name))
    return;
  snprintf (sym, sizeof sym, "mojo_%s", name);
  c1_sys = sys;
  c1_moj = (fn1) msym (sym);
  c1_name = name;
  start (name);
  for (int i = 0; i < ncommon; i++)
    check1_nb (common_edges[i]);
  for (int i = 0; i < nedges; i++)
    {
      check1_nb (edges[i]);
      check1_nb (-edges[i]);
    }
  for (int j = 0; j < ndoms; j++)
    for (long i = 0; i < nper; i++)
      check1 (gen (&doms[j]));
  finish (name);
}

/* ---- two-argument double functions ---- */
static fn2 c2_sys, c2_moj;
static const char *c2_name;
static void
check2 (double x, double y)
{
  uint64_t want = U (c2_sys (x, y)), got = U (c2_moj (x, y));
  ntests++;
  if (want != got)
    bad2 (c2_name, x, y, want, got);
}

struct dom2
{
  struct dom x, y;
};

static void
test2 (const char *name, fn2 sys, const double *edges, int nedges, const struct dom2 *doms,
       int ndoms, long nper)
{
  char sym[64];
  if (!selected (name))
    return;
  snprintf (sym, sizeof sym, "mojo_%s", name);
  c2_sys = sys;
  c2_moj = (fn2) msym (sym);
  c2_name = name;
  start (name);
  /* A small edge set crossed with itself, then each common edge against random values.  */
  static double e[1024];
  int ne = 0;
  static const uint64_t bits[] = {
    0, 0x8000000000000000ULL, 1, 0x8000000000000001ULL, 0x000FFFFFFFFFFFFFULL,
    0x0010000000000000ULL, 0x7FEFFFFFFFFFFFFFULL, 0xFFEFFFFFFFFFFFFFULL,
    0x7FF0000000000000ULL, 0xFFF0000000000000ULL, 0x7FF8000000000000ULL,
    0xFFF8000000000000ULL, 0x7FF8000000000123ULL, 0x7FF0000000000001ULL,
    0xFFF4000000000456ULL, 0x7FF0000000000ABCULL,
  };
  for (unsigned i = 0; i < sizeof bits / sizeof bits[0]; i++)
    e[ne++] = D (bits[i]);
  static const double v[] = {1, -1, 2, -2, 0.5, -0.5, 3, -3, 1.5, -1.5, 10, -10, 0.1, 100,
			     1e-300, 1e300, 0x1p-1022, 0x1p1023, 0x1.8p1023, 1e-310};
  for (unsigned i = 0; i < sizeof v / sizeof v[0]; i++)
    e[ne++] = v[i];
  for (int i = 0; i < nedges && ne < 1000; i++)
    {
      e[ne++] = edges[i];
      e[ne++] = -edges[i];
    }
  for (int i = 0; i < ne; i++)
    for (int j = 0; j < ne; j++)
      check2 (e[i], e[j]);
  struct dom all = ALL_LOG;
  for (int i = 0; i < ncommon; i++)
    for (int k = 0; k < 20; k++)
      {
	check2 (common_edges[i], gen (&all));
	check2 (gen (&all), common_edges[i]);
      }
  for (int j = 0; j < ndoms; j++)
    for (long i = 0; i < nper; i++)
      check2 (gen (&doms[j].x), gen (&doms[j].y));
  finish (name);
}

/* ---- functions with other signatures ---- */
typedef long (*fnl) (double);
typedef double (*fnfrexp) (double, int *);
typedef float (*fnfrexpf) (float, int *);
typedef long double (*fnfrexpl) (long double, int *);
typedef double (*fnldexp) (double, int);
typedef void (*fnsincos) (double, double *, double *);

static void
test_lround (const struct dom *doms, int ndoms, long nper)
{
  if (!selected ("lround"))
    return;
  fnl sys = lround, moj = (fnl) msym ("mojo_lround");
  start ("lround");
  double xs[8192 + 64];
  int n = 0;
  for (int i = 0; i < ncommon; i++)
    xs[n++] = common_edges[i];
  static const double ex[] = {0x1p62, 0x1p63, 0x1.fffffffffffffp62, -0x1p63, -0x1.0000000000001p63,
			      0x1p52, 0x1p52 + 1, 0x1p52 - 0.5, 0x1p53 - 1, 0.5, 1.5, 2.5,
			      0x1.fffffffffffffp-2};
  for (unsigned i = 0; i < sizeof ex / sizeof ex[0]; i++)
    {
      xs[n++] = ex[i];
      xs[n++] = -ex[i];
    }
  for (int i = 0; i < n; i++)
    for (int k = -3; k <= 3; k++)
      {
	double x = xs[i];
	for (int j = 0; j < (k < 0 ? -k : k) && isfinite (x); j++)
	  x = nextafter (x, k < 0 ? -INFINITY : INFINITY);
	long w = sys (x), g = moj (x);
	ntests++;
	if (w != g)
	  bad1 ("lround", x, (uint64_t) w, (uint64_t) g);
      }
  for (int j = 0; j < ndoms; j++)
    for (long i = 0; i < nper; i++)
      {
	double x = gen (&doms[j]);
	long w = sys (x), g = moj (x);
	ntests++;
	if (w != g)
	  bad1 ("lround", x, (uint64_t) w, (uint64_t) g);
      }
  finish ("lround");
}

static void
check_frexp (fnfrexp sys, double (*mm) (double), int (*me) (double), double x)
{
  int we;
  uint64_t w = U (sys (x, &we)), g = U (mm (x));
  int ge = me (x);
  ntests++;
  if (w != g || we != ge)
    bad1 ("frexp", x, w ^ ((uint64_t) (unsigned) we << 1), g ^ ((uint64_t) (unsigned) ge << 1));
}

static void
test_frexp (void)
{
  if (!selected ("frexp"))
    return;
  double (*mm) (double) = (double (*) (double)) msym ("mojo_frexp_m");
  int (*me) (double) = (int (*) (double)) msym ("mojo_frexp_e");
  start ("frexp");
  for (int i = 0; i < ncommon; i++)
    check_frexp (frexp, mm, me, common_edges[i]);
  struct dom d = ALL_LOG, e = EP_RANGE;
  for (long i = 0; i < 1000000; i++)
    check_frexp (frexp, mm, me, gen (&d));
  for (long i = 0; i < 1000000; i++)
    check_frexp (frexp, mm, me, gen (&e));
  for (long i = 0; i < 1000000; i++)
    check_frexp (frexp, mm, me, D (rnd ()));
  finish ("frexp");
}

static void
test_frexpf (void)
{
  if (!selected ("frexpf"))
    return;
  float (*mm) (float) = (float (*) (float)) msym ("mojo_frexpf_m");
  int (*me) (float) = (int (*) (float)) msym ("mojo_frexpf_e");
  start ("frexpf");
  /* Every float bit pattern.  */
  for (uint64_t b = 0; b <= 0xFFFFFFFFULL; b++)
    {
      uint32_t u = (uint32_t) b, wu, gu;
      float x, w, g;
      int we, ge;
      memcpy (&x, &u, 4);
      w = frexpf (x, &we);
      g = mm (x);
      ge = me (x);
      memcpy (&wu, &w, 4);
      memcpy (&gu, &g, 4);
      ntests++;
      if (wu != gu || we != ge)
	bad1 ("frexpf", x, ((uint64_t) wu << 32) | (unsigned) we, ((uint64_t) gu << 32) | (unsigned) ge);
    }
  finish ("frexpf");
}

static void
check_frexpl (uint16_t se, uint64_t m, uint16_t (*mse) (uint16_t, uint64_t),
	      uint64_t (*mm) (uint16_t, uint64_t), int (*me) (uint16_t, uint64_t))
{
  long double x = 0, w;
  unsigned char buf[16] = {0};
  memcpy (buf, &m, 8);
  memcpy (buf + 8, &se, 2);
  memcpy (&x, buf, 10);
  int we;
  w = frexpl (x, &we);
  memset (buf, 0, sizeof buf);
  memcpy (buf, &w, 10);
  uint64_t wm;
  uint16_t wse;
  memcpy (&wm, buf, 8);
  memcpy (&wse, buf + 8, 2);
  uint16_t gse = mse (se, m);
  uint64_t gm = mm (se, m);
  int ge = me (se, m);
  ntests++;
  if (wm != gm || wse != gse || we != ge)
    {
      if (nbad < 6)
	printf ("  MISMATCH frexpl(%04x %016lx): libm %04x %016lx %d mojo %04x %016lx %d\n", se,
		(unsigned long) m, wse, (unsigned long) wm, we, gse, (unsigned long) gm, ge);
      nbad++;
    }
}

static void
test_frexpl (void)
{
  if (!selected ("frexpl"))
    return;
  uint16_t (*mse) (uint16_t, uint64_t) = (uint16_t (*) (uint16_t, uint64_t)) msym ("mojo_frexpl_se");
  uint64_t (*mm) (uint16_t, uint64_t) = (uint64_t (*) (uint16_t, uint64_t)) msym ("mojo_frexpl_m");
  int (*me) (uint16_t, uint64_t) = (int (*) (uint16_t, uint64_t)) msym ("mojo_frexpl_e");
  start ("frexpl");
  static const uint64_t ms[] = {0, 1, 0x8000000000000000ULL, 0x8000000000000001ULL,
				0xC000000000000000ULL, 0xFFFFFFFFFFFFFFFFULL, 0x7FFFFFFFFFFFFFFFULL,
				0x4000000000000000ULL, 0x4000000000000123ULL, 0x0000000100000000ULL};
  static const uint16_t ses[] = {0, 1, 2, 0x3FFE, 0x3FFF, 0x4000, 0x7FFE, 0x7FFF};
  for (unsigned i = 0; i < sizeof ms / sizeof ms[0]; i++)
    for (unsigned j = 0; j < sizeof ses / sizeof ses[0]; j++)
      {
	check_frexpl (ses[j], ms[i], mse, mm, me);
	check_frexpl (ses[j] | 0x8000, ms[i], mse, mm, me);
      }
  /* Every double converted to long double (what a C++ caller passing a double gives).  */
  struct dom d = ALL_LOG;
  for (long i = 0; i < 1000000; i++)
    {
      long double x = gen (&d);
      unsigned char buf[16] = {0};
      memcpy (buf, &x, 10);
      uint64_t m;
      uint16_t se;
      memcpy (&m, buf, 8);
      memcpy (&se, buf + 8, 2);
      check_frexpl (se, m, mse, mm, me);
    }
  /* Random bit patterns, including subnormals, unnormals and pseudo-NaNs.  */
  for (long i = 0; i < 1000000; i++)
    {
      uint64_t m = rnd ();
      uint16_t se = (uint16_t) rnd ();
      if (i % 4 == 0)
	se &= 0x8000; /* subnormal or pseudo-denormal */
      if (i % 4 == 1)
	m >>= rnd () % 64;
      check_frexpl (se, m, mse, mm, me);
    }
  finish ("frexpl");
}

static void
check_ldexp (fnldexp sys, fnldexp moj, double x, int e)
{
  uint64_t w = U (sys (x, e)), g = U (moj (x, e));
  ntests++;
  if (w != g)
    bad2 ("ldexp", x, (double) e, w, g);
}

static void
test_ldexp (void)
{
  if (!selected ("ldexp"))
    return;
  fnldexp moj = (fnldexp) msym ("mojo_ldexp");
  start ("ldexp");
  static const int es[] = {0, 1, -1, 2, -2, 52, -52, 53, -53, 54, -54, 1022, -1022, 1023, -1023,
			   1024, -1024, 1074, -1074, 1075, -1075, 2046, -2046, 2098, -2098,
			   50000, -50000, 50001, -50001, 2147483647, -2147483647 - 1, 100000, -100000};
  for (int i = 0; i < ncommon; i++)
    for (unsigned j = 0; j < sizeof es / sizeof es[0]; j++)
      check_ldexp (ldexp, moj, common_edges[i], es[j]);
  struct dom d = ALL_LOG, u = EP_RANGE;
  for (long i = 0; i < 1000000; i++)
    check_ldexp (ldexp, moj, gen (&d), (int) (rnd () % 4400) - 2200);
  for (long i = 0; i < 1000000; i++)
    check_ldexp (ldexp, moj, gen (&u), (int) (rnd () % 200) - 100);
  for (long i = 0; i < 1000000; i++)
    check_ldexp (ldexp, moj, gen (&d), (int) rnd ());
  finish ("ldexp");
}

static void
check3 (fn3 sys, fn3 moj, double x, double y, double z)
{
  uint64_t w = U (sys (x, y, z)), g = U (moj (x, y, z));
  ntests++;
  if (w != g)
    {
      if (nbad < 6)
	printf ("  MISMATCH fma(%016lx, %016lx, %016lx): libm %016lx mojo %016lx\n",
		(unsigned long) U (x), (unsigned long) U (y), (unsigned long) U (z),
		(unsigned long) w, (unsigned long) g);
      nbad++;
    }
}

static void
test_fma (void)
{
  if (!selected ("fma"))
    return;
  fn3 moj = (fn3) msym ("mojo_fma");
  start ("fma");
  static const uint64_t bits[] = {
    0, 0x8000000000000000ULL, 1, 0x3FF0000000000000ULL, 0xBFF0000000000000ULL,
    0x7FEFFFFFFFFFFFFFULL, 0x7FF0000000000000ULL, 0xFFF0000000000000ULL,
    0x7FF8000000000000ULL, 0xFFF8000000000001ULL, 0x7FF8000000000002ULL,
    0x7FF0000000000003ULL, 0xFFF0000000000004ULL, 0x0010000000000000ULL,
    0x3CA0000000000000ULL, 0x4340000000000000ULL,
  };
  int n = sizeof bits / sizeof bits[0];
  for (int i = 0; i < n; i++)
    for (int j = 0; j < n; j++)
      for (int k = 0; k < n; k++)
	check3 (fma, moj, D (bits[i]), D (bits[j]), D (bits[k]));
  struct dom d = ALL_LOG, u = EP_RANGE;
  for (long i = 0; i < 1000000; i++)
    check3 (fma, moj, gen (&d), gen (&d), gen (&d));
  for (long i = 0; i < 1000000; i++)
    check3 (fma, moj, gen (&u), gen (&u), gen (&u));
  for (long i = 0; i < 1000000; i++)
    {
      /* Products close to -z, where cancellation exposes the exact product.  */
      double x = gen (&u), y = gen (&u);
      double z = -(x * y) * (1 + (unif01 () - 0.5) * 0x1p-50);
      check3 (fma, moj, x, y, z);
    }
  finish ("fma");
}

static void
check_sincos (void (*ms) (double, double *, double *), double (*m_s) (double),
	      double (*m_c) (double), double x)
{
  double ws, wc;
  ms (x, &ws, &wc);
  uint64_t gs = U (m_s (x)), gc = U (m_c (x));
  ntests++;
  if (U (ws) != gs || U (wc) != gc)
    {
      if (nbad < 6)
	printf ("  MISMATCH sincos(%a [%016lx]): libm %016lx %016lx mojo %016lx %016lx\n", x,
		(unsigned long) U (x), (unsigned long) U (ws), (unsigned long) U (wc),
		(unsigned long) gs, (unsigned long) gc);
      nbad++;
    }
}

static void
test_sincos (const double *edges, int nedges, const struct dom *doms, int ndoms, long nper)
{
  if (!selected ("sincos"))
    return;
  void (*sys) (double, double *, double *) = sincos;
  double (*m_s) (double) = (double (*) (double)) msym ("mojo_sincos_s");
  double (*m_c) (double) = (double (*) (double)) msym ("mojo_sincos_c");
  start ("sincos");
  for (int i = 0; i < ncommon; i++)
    check_sincos (sys, m_s, m_c, common_edges[i]);
  for (int i = 0; i < nedges; i++)
    {
      double u = edges[i], d = edges[i];
      check_sincos (sys, m_s, m_c, u);
      check_sincos (sys, m_s, m_c, -u);
      for (int k = 0; k < 3; k++)
	{
	  u = nextafter (u, INFINITY);
	  d = nextafter (d, -INFINITY);
	  check_sincos (sys, m_s, m_c, u);
	  check_sincos (sys, m_s, m_c, d);
	  check_sincos (sys, m_s, m_c, -u);
	  check_sincos (sys, m_s, m_c, -d);
	}
    }
  for (int j = 0; j < ndoms; j++)
    for (long i = 0; i < nper; i++)
      check_sincos (sys, m_s, m_c, gen (&doms[j]));
  finish ("sincos");
}

/* ---- registry ---- */
#define N(a) (int) (sizeof (a) / sizeof ((a)[0]))
#define NPER 1000000

int
main (int argc, char **argv)
{
  nsel = argc - 1;
  sel = argv + 1;
  mlib = dlopen ("./build/libm_mojo.so", RTLD_NOW | RTLD_LOCAL);
  if (mlib == NULL)
    {
      fprintf (stderr, "%s\n", dlerror ());
      return 2;
    }
  init_common ();

  /* Rounding: integers and half-integers around every binary exponent.  */
  {
    static const double e[] = {0x1p51, 0x1p52, 0x1p53, 0x1p51 + 0.5, 0x1p52 - 0.5, 0.5, 1.5,
			       0x1.fffffffffffffp-2, 0x1p-1, 0x1p-2, 0x1.0000000000001p0};
    static const struct dom d[] = {ALL_LOG, EP_RANGE, {LOG, 1000, 1100}, {HALFINTS, -1e6, 1e6}};
    test1 ("floor", floor, e, N (e), d, N (d), NPER);
    test1 ("ceil", ceil, e, N (e), d, N (d), NPER);
    test1 ("round", round, e, N (e), d, N (d), NPER);
    static const struct dom dl[] = {ALL_LOG, EP_RANGE, {LOG, 1000, 1100}, {HALFINTS, -1e6, 1e6},
				    {LOG, 1060, 1090}};
    test_lround (dl, N (dl), NPER);
  }
  test_frexp ();
  test_frexpf ();
  test_frexpl ();
  test_ldexp ();
  {
    static const double e[] = {1, 0x1p-1022, 0x1p1023};
    static const struct dom2 d[] = {
      {ALL_LOG, ALL_LOG}, {EP_RANGE, EP_RANGE}, {{BITS}, {BITS}}, {{LOG, 1000, 1100}, {LOG, 1000, 1100}},
    };
    test2 ("nextafter", nextafter, e, N (e), d, N (d), NPER);
    test2 ("fmax", fmax, e, N (e), d, N (d), NPER);
    test2 ("fmin", fmin, e, N (e), d, N (d), NPER);
  }
  test_fma ();
  {
    static const double e[] = {0x1p-1022, 0x1p1023};
    static const struct dom d[] = {ALL_LOG, EP_RANGE, {LOGPOS, 1, 2046}, {BITS}};
    test1 ("sqrt", sqrt, e, N (e), d, N (d), NPER);
  }
  {
    static const double e[] = {3, 7, 0x1p-1022, 0x1p-1060, 0x1p1023, 0x1.fffffffffffffp1023,
			       0x1p52, 0x1p53, 0x1p-970, 0x1p-969, 0x1p1022};
    static const struct dom2 d[] = {
      {ALL_LOG, ALL_LOG},
      {EP_RANGE, EP_RANGE},
      {EP_RANGE, {UNI, 0.001, 50}},
      {{LOG, 1023, 1100}, {LOG, 1000, 1030}},
      {{LOG, 0, 60}, {LOG, 0, 60}},
      {{LOG, 1900, 2046}, {LOG, 0, 2046}},
      {{LOG, 0, 2046}, {LOG, 0, 100}},
      {{BITS}, {BITS}},
    };
    test2 ("fmod", fmod, e, N (e), d, N (d), NPER);
    test2 ("remainder", remainder, e, N (e), d, N (d), NPER);
  }

  /* exp, expm1: overflow/underflow thresholds and every branch of the reduction.  */
  {
    static const double e[] = {709.782712893384, 709.7827128933841, 709.78271289338397, 708.39641853226408,
			       745.13321910194122, 745.1332191019411, 744.44007192138122, 708.39641853226412,
			       512, 1024, 0x1p-54, 0x1p-55, 0x1.62e42fefa39efp-1, 0.34657359027997264,
			       1.0397207708399179, 38.816242111356935, 56 * 0.6931471805599453,
			       0x1p-29, 0x1p-1022, 0.25, 1e-5, 20 * 0.6931471805599453};
    static const struct dom d[] = {ALL_LOG, EP_RANGE, {UNI, -750, 710}, {UNI, -1, 1},
				   {LOG, 0x3C0, 0x409}, {UNI, -40, 45}};
    test1 ("exp", exp, e, N (e), d, N (d), NPER);
    test1 ("expm1", expm1, e, N (e), d, N (d), NPER);
  }
  /* log, log1p, log10: near 1, subnormals, the table's interval edges.  */
  {
    static const double e[] = {1 - 0x1p-4, 1 + 0x1.09p-4, 0x1.6p-1, 0x1.6p0, 0x1.6955p-1, 0.41422,
			       0.4142135623730950, -0.2929, -0.29289321881345254, 0x1p-29, 0x1p-54,
			       0x1p-20, 0x1p53, 0x1p54, 10, 100, 1000, 1e-300, 0x1.6a09ep0, 0.999999,
			       1.000001, -0.999999999};
    static const struct dom d[] = {ALL_LOG, {LOGPOS, 0, 2046}, EP_RANGE, {UNI, 0.9, 1.1},
				   {UNI, 1 - 0x1p-4, 1 + 0x1.09p-4}, {LOGPOS, 0, 1}, {UNI, -1, 1},
				   {UNI, -0.3, 0.42}};
    test1 ("log", log, e, N (e), d, N (d), NPER);
    test1 ("log1p", log1p, e, N (e), d, N (d), NPER);
    test1 ("log10", log10, e, N (e), d, N (d), NPER);
  }
  /* pow: integers and half-integers, x near 1, the overflow and underflow edges.  */
  {
    static const double e[] = {0.5, 2, 3, 1e-310, 0x1p-1074, 0x1p-65, 0x1p63, 0x1.749p62, 1075,
			       1024, -1074, -1075, 1023.9999, 0x1.fffffffffffffp-1, 0x1.0000000000001p0};
    static const struct dom2 d[] = {
      {{LOGPOS, 0, 2046}, ALL_LOG},
      {ALL_LOG, ALL_LOG},
      {EP_RANGE, {UNI, -10, 10}},
      {{UNI, 0, 1000}, {UNI, -5, 5}},
      {ALL_LOG, {INTS, -60, 60}},
      {{UNI, -10, 10}, {INTS, -400, 400}},
      {{LOGPOS, 0, 2046}, {HALFINTS, -20, 20}},
      {{UNI, 0.5, 2}, {LOG, 0x408, 0x412}},
      {{UNI, 0.999, 1.001}, {UNI, -1e6, 1e6}},
      {{LOGPOS, 0, 2046}, {UNI, -2, 2}},
      {{UNI, 1, 100}, {UNI, 100, 200}},
    };
    test2 ("pow", pow, e, N (e), d, N (d), NPER);
  }

  /* sin, cos, sincos, tan: every branch boundary and multiples of pi/2, near and far.  */
  {
    static double e[64];
    int ne = 0;
    static const double base[] = {0x1p-26, 0x1p-27, 0.855469, 0.85546875, 2.426265, 2.4262650013,
				  105414350, 105414351, 0.126, 1.259e-8, 0.0608, 0.787, 25, 1e8,
				  1.2589993048095494e-08, 0.060799986124038696, 0.78699970245361328,
				  0x1.921fb54442d18p0, 0x1.921fb54442d18p1, 0x1.921fb54442d18p2,
				  0x1.921fb54442d18p20, 0x1.921fb54442d18p40, 0x1.921fb54442d18p100,
				  0x1.921fb54442d18p1000, 1e22, 1e300, 0x1p1023, 3.14159, 6.28318,
				  0x1.0p-1022, 2.7755575615628914e-17};
    for (unsigned i = 0; i < sizeof base / sizeof base[0]; i++)
      e[ne++] = base[i];
    static const struct dom d[] = {ALL_LOG,
				   EP_RANGE,
				   {UNI, -10, 10},
				   {UNI, -6.2831853, 6.2831853},
				   {LOG, 0x3C0, 0x420},
				   {LOG, 0x419, 0x7FE},
				   {PIMULT, -1000, 1000},
				   {PIMULT, -1e7, 1e7},
				   {PIMULT, -1e12, 1e12}};
    test1 ("sin", sin, e, ne, d, N (d), NPER);
    test1 ("cos", cos, e, ne, d, N (d), NPER);
    test1 ("tan", tan, e, ne, d, N (d), NPER);
    test_sincos (e, ne, d, N (d), NPER);
  }
  /* asin, acos: every table interval and the edges of the square-root branch.  */
  {
    static const double e[] = {0x1p-26, 0x1p-3, 0.25, 0.5, 0.75, 0.921875, 0.953125, 0.96875, 1,
			       2.7755575615628914e-17, 0x1.fffffffffffffp-1, 0.9999999999999999,
			       0.3, 0.6, 0.85, 0.93, 0.96, 0.99};
    static const struct dom d[] = {ALL_LOG, EP_RANGE, {UNI, -1, 1}, {LOG, 0x3B0, 0x3FF},
				   {UNI, 0.95, 1}, {UNI, -1, -0.95}, {UNI, -1.5, 1.5}};
    test1 ("asin", asin, e, N (e), d, N (d), NPER);
    test1 ("acos", acos, e, N (e), d, N (d), NPER);
  }
  /* atan, atan2.  */
  {
    static const double e[] = {1.29047776908919331617653369903564453125e-8, 0.0625, 1, 16,
			       5.805361265115136e15, 0.5, 2, 4, 8, 0.0624999, 16.0001};
    static const struct dom d[] = {ALL_LOG, EP_RANGE, {UNI, -20, 20}, {LOG, 0x3E0, 0x440},
				   {UNI, -1, 1}};
    test1 ("atan", atan, e, N (e), d, N (d), NPER);
    static const struct dom2 d2[] = {
      {ALL_LOG, ALL_LOG},
      {EP_RANGE, EP_RANGE},
      {{UNI, -1, 1}, {UNI, -1, 1}},
      {{UNI, -100, 100}, {UNI, -1, 1}},
      {{LOG, 0x3C0, 0x440}, {LOG, 0x3C0, 0x440}},
      {{LOG, 0, 100}, {LOG, 0, 100}},
      {{LOG, 1950, 2046}, {LOG, 1950, 2046}},
      {{LOG, 0x3FF, 0x3FF}, {LOG, 0x3FF, 0x3FF}},
    };
    test2 ("atan2", atan2, e, N (e), d2, N (d2), NPER);
  }
  /* erf, erfc, tanh.  */
  {
    static const double e[] = {0.84375, 1.25, 1 / 0.35, 2.857142857142857, 6, 28, 22, 0x1p-28,
			       0x1p-56, 0x1p-55, 0.25, 1, 26.5, 27.2, 0x1p-1020, 0x1.0p-1015};
    static const struct dom d[] = {ALL_LOG, EP_RANGE, {UNI, -6, 6}, {UNI, -30, 30},
				   {LOG, 0x3B0, 0x404}, {UNI, -1, 1}};
    test1 ("erf", erf, e, N (e), d, N (d), NPER);
    test1 ("erfc", erfc, e, N (e), d, N (d), NPER);
    test1 ("tanh", tanh, e, N (e), d, N (d), NPER);
  }

  printf ("TOTAL      tested %10ld  mismatches %ld\n", total_tests, total_bad);
  return total_bad != 0;
}

import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

# full 6-tap rows (slot5 / a5, b5 included) - section 10.3
A = [0.816548258000, -3.739348271000, 6.876758658000,
     -6.345865412532, 2.937512250000, -0.545510875000]
B = [5.181249367000, -11.251843168000, 13.110028967961,
     -8.645326026000, 3.060285376000, -0.454489125000]

c = [A[i] + B[i] for i in range(6)]
ref = [6.0, -15.0, 20.0, -15.0, 6.0, -1.0]          # 1 - (1-z^-1)^6

print("A+B (all 6 taps) vs the order-6 binomial 1-(1-z^-1)^6")
for i in range(6):
    print("  z^-%-2d  %14.9f   %14.9f   diff %+.3e" % (i, c[i], ref[i], c[i] - ref[i]))
print("  max abs diff = %.3e   max rel = %.2e"
      % (max(abs(c[i] - ref[i]) for i in range(6)),
         max(abs(c[i] - ref[i]) for i in range(6)) / max(abs(v) for v in ref)))

poly = [1.0] + [-v for v in c]
r = np.roots(poly)
print("\ncharacteristic polynomial l^6 - sum (A[i]+B[i]) l^(5-i)")
print("  poles = [%s]" % ", ".join("%+.4f%+.4fj" % (z.real, z.imag) for z in r))
print("  max |pole| = %.9f   min |pole| = %.9f"
      % (max(abs(z) for z in r), min(abs(z) for z in r)))

print("\n5-tap live version (slot5 never written, a5/b5 dead)")
c5 = c[:5]
poly5 = [1.0] + [-v for v in c5]
r5 = np.roots(poly5)
print("  poles = [%s]" % ", ".join("%+.4f%+.4fj" % (z.real, z.imag) for z in r5))
print("  max |pole| = %.9f" % max(abs(z) for z in r5))

# what the leaky realisation has to do to get the same null
print("\nfor comparison, our leaky FIR B(z) = 1-(1-a z^-1)^N puts every pole at")
print("radius a, so its DC null is (1-a)^N deep and it is stable for a < 1:")
for N in (4, 5, 6):
    for a in (0.5, 0.6, 0.7, 0.8):
        print("    N=%d a=%.1f  null %6.1f dB   |F|max ~ %5.2f"
              % (N, a, 20 * np.log10((1 - a) ** N), 1 + (2 * a) ** N))
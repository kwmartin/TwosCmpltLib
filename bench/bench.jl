# Per-operation timings for TwosCmpltLib (median ns/op), the Julia side of the speed
# comparison with the Python runner (CarrySave tests/test_twoscmplt_vectors.py) and the Swift
# runner (TwosCmpltVectors). Suite wall time is measured by timing the three runners themselves.
#
# usage:  julia --project=test bench/bench.jl     (BenchmarkTools lives in the test environment)
using TwosCmpltLib
using BenchmarkTools
import TwosCmpltLib: TwoCmplt, add, sub, mul, divq, fdivq, remq, floormodq, multN,
                    sgnd, resize, trunc, slctBts, joinBts, csA3, csAddN, concatSegs,
                    toDbl, hex, xor

const A = TwoCmplt(12345; nbits = 16, signed = true)
const B = TwoCmplt(-678; nbits = 16, signed = true)
const C = TwoCmplt(255; nbits = 8)
const D = TwoCmplt(1; nbits = 8)
const I = 7

ops = [
    ("noop",      () -> A),   # harness baseline: closure call + measurement only
    ("add",       () -> add(A, B)),
    ("sub",       () -> sub(A, B)),
    ("mul",       () -> mul(A, B)),
    ("multN r8",  () -> multN(A, B; rshift = 8)),
    ("divq",      () -> divq(A, B)),
    ("fdivq",     () -> fdivq(A, B)),
    ("remq",      () -> remq(A, B)),
    ("floormodq", () -> floormodq(A, B)),
    ("and",       () -> A & B),
    ("or",        () -> A | B),
    ("xor",       () -> xor(A, B)),
    ("shl",       () -> A << 3),
    ("shr",       () -> A >> 3),
    ("addI",      () -> add(A, I)),
    ("slct",      () -> slctBts(A, 15, 8)),
    ("join",      () -> joinBts(C, D)),
    ("csA3",      () -> csA3(C, C, C)),
    ("csAddN x4", () -> csAddN([C, C, C, C])),
    ("sgnd",      () -> sgnd(A)),
    ("resize",    () -> resize(A, 24)),
    ("trunc",     () -> trunc(A, 8)),
    ("concat",    () -> concatSegs([C, D, I])),
    ("toDbl",     () -> toDbl(A)),
    ("hex",       () -> hex(A)),
]

println("op             median ns/op")
for (name, f) in ops
    t = @benchmark $f()
    println(rpad(name, 15), round(median(t.times); digits = 1), " ns")
end
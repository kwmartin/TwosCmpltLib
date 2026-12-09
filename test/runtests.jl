# Vector runner for TwosCmpltLib — the Julia counterpart of the Python runner
# (CarrySave tests/test_twoscmplt_vectors.py) and the Swift runner (TwosCmpltVectors).
#
# Reads the shared vectors (tests/twoscmplt_vectors.yaml in CarrySave; the expected outputs
# were generated from the Python reference), computes every case with this library and
# compares field by field: a TwoCmplt by v, n, s, o, c, z; a pair by both; a scalar by value.
#
# usage:  julia --project=test test/runtests.jl [vectors.yaml] [op-filter]
#   (the path may also come from the environment variable TWOSCMLTPLIB_VECTORS; Pkg.test
#    passes no ARGS, so the default path is used there)
# Prints one line per failing case (up to 20) and a summary; exit status 1 on any failure.

using TwosCmpltLib
using YAML
import TwosCmpltLib: TwoCmplt, add, sub, mul, divq, fdivq, remq, floormodq, multN,
                    absq, andR, orR, xorR, selBit, slctBts, selBits, joinBts, getBts,
                    setBit, setBits, set, setNbits, resize, trunc, sgnd, unsgnd,
                    toDbl, hex, bin, concatSegs, csA3, csAddN, csAdd2Subt1, csAdd3Subt1

const DEFAULT_VECTORS = "/home/Dropbox/programming/Python/CarrySave/tests/twoscmplt_vectors.yaml"

tc(d) = TwoCmplt(d["v"]; nbits = d["n"], signed = d["s"])

# NOTE: the (; ...) form is the unambiguous NamedTuple literal — a single-field (x = x)
# parses as an assignment and would return the bare value.
enc(x::TwoCmplt) = (; v = x.val, n = Int(x.nbits), s = x.signed, o = x.ovflw, c = x.crry,
                    z = x.val == 0)
enc(x::Tuple{TwoCmplt,TwoCmplt}) = (; p = [enc(x[1]), enc(x[2])])
enc(x) = (; x = x)

function scalarEq(a, b)
    if a isa Bool || b isa Bool
        return a isa Bool && b isa Bool && a == b
    elseif a isa Integer && b isa Integer
        return a == b
    elseif a isa Real && b isa Real
        return Float64(a) == Float64(b)
    elseif a isa String && b isa String
        return a == b
    end
    return false
end

"""Fields of `got` (a NamedTuple from `enc`) that differ from `want` (the YAML expect Dict)."""
function fieldsDiffer(got::NamedTuple, want)
    if haskey(want, "p")
        out = String[]
        for (j, (g, w)) in enumerate(zip(got.p, want["p"]))
            for f in fieldsDiffer(g, w)
                push!(out, "$j.$f")
            end
        end
        return out
    end
    sort!(string.(collect(keys(got)))) == sort!(collect(keys(want))) || return ["kind"]
    out = String[]
    for key in keys(got)
        scalarEq(got[key], want[string(key)]) || push!(out, string(key))
    end
    return out
end

function compute(c)
    op = c["op"]
    A = haskey(c, "a") ? tc(c["a"]) : nothing
    B = haskey(c, "b") ? tc(c["b"]) : nothing
    i = get(c, "i", 0)
    k = get(c, "k", 0)
    k2 = get(c, "k2", 0)
    # two TwoCmplt operands
    if op == "add"; enc(A + B)
    elseif op == "sub"; enc(A - B)
    elseif op == "mul"; enc(A * B)
    elseif op == "div"; enc(A / B)
    elseif op == "mod"; enc(A % B)
    elseif op == "fdiv"; enc(fdivq(A, B))
    elseif op == "fmod"; enc(floormodq(A, B))
    elseif op == "and"; enc(A & B)
    elseif op == "or"; enc(A | B)
    elseif op == "xor"; enc(TwosCmpltLib.xoro(A, B))
    elseif op == "eq"; enc(A == B)
    elseif op == "ne"; enc(A != B)
    elseif op == "lt"; enc(A < B)
    elseif op == "le"; enc(A <= B)
    elseif op == "gt"; enc(A > B)
    elseif op == "ge"; enc(A >= B)
    elseif op == "iadd"; enc(add(A, B))
    elseif op == "isub"; enc(sub(A, B))
    elseif op == "join"; enc(joinBts(A, B))
    elseif op == "csa"; enc(csA3(A, B, tc(c["c3"])))
    elseif op == "multN"; enc(multN(A, B; rshift = k))
    elseif op == "multNt"; enc(multN(A, B; rshift = k, roundmode = :trunc))
    elseif op == "mulT"; enc(mul(A, B; truncate = true))
    elseif op == "addS"; enc(add(A, B; mode = :saturate))
    elseif op == "subS"; enc(sub(A, B; mode = :saturate))
    # a TwoCmplt and an Int
    elseif op == "addI"; enc(A + i)
    elseif op == "subI"; enc(A - i)
    elseif op == "mulI"; enc(A * i)
    elseif op == "divI"; enc(A / i)
    elseif op == "modI"; enc(A % i)
    elseif op == "fdivI"; enc(fdivq(A, i))
    elseif op == "fmodI"; enc(floormodq(A, i))
    elseif op == "andI"; enc(A & i)
    elseif op == "orI"; enc(A | i)
    elseif op == "xorI"; enc(TwosCmpltLib.xoro(A, i))
    elseif op == "eqI"; enc(A == i)
    elseif op == "neI"; enc(A != i)
    elseif op == "ltI"; enc(A < i)
    elseif op == "leI"; enc(A <= i)
    elseif op == "gtI"; enc(A > i)
    elseif op == "geI"; enc(A >= i)
    elseif op == "iaddI"; enc(add(A, i))
    elseif op == "isubI"; enc(sub(A, i))
    elseif op == "raddI"; enc(i + A)
    elseif op == "rsubI"; enc(i - A)
    elseif op == "rmulI"; enc(i * A)
    # one TwoCmplt
    elseif op == "neg"; enc(-A)
    elseif op == "inv"; enc(~A)
    elseif op == "abs"; enc(absq(A))
    elseif op == "shl"; enc(A << k)
    elseif op == "shr"; enc(A >> k)
    elseif op == "sgnd"; enc(sgnd(A))
    elseif op == "unsgnd"; enc(unsgnd(A))
    elseif op == "resize"; enc(resize(A, k))
    elseif op == "trunc"; enc(trunc(A, k))
    elseif op == "slct"; enc(slctBts(A, k, k2))
    elseif op == "selBit"; enc(selBit(A, k))
    elseif op == "selBits"; enc(selBits(A, k, k2))
    elseif op == "andR"; enc(andR(A))
    elseif op == "orR"; enc(orR(A))
    elseif op == "xorR"; enc(xorR(A))
    elseif op == "toDbl"; enc(toDbl(A))
    elseif op == "hex"; enc(hex(A))
    elseif op == "bin"; enc(bin(A))
    elseif op == "getBts"; enc(getBts(A))
    elseif op == "setBit"; enc(setBit(A, k2, k))
    elseif op == "setBits"; enc(setBits(A, i, k, k2))
    elseif op == "set"; enc(set(A, i))
    elseif op == "setNbits"; enc(setNbits(A, k))
    elseif op == "setNbitsNM"; enc(resize(A, k))
    # lists
    elseif op == "concat"
        segs = [s isa Dict ? tc(s) : Int(s) for s in c["segs"]]
        enc(concatSegs(segs))
    elseif op == "csAddN"; enc(csAddN([tc(x) for x in c["list"]]))
    elseif op == "csAdd2Subt1"; enc(csAdd2Subt1([tc(x) for x in c["list"]]))
    elseif op == "csAdd3Subt1"; enc(csAdd3Subt1([tc(x) for x in c["list"]]))
    else
        error("unknown op $op")
    end
end

function run_vectors(cases, opfilter)
    fails = total = 0
    for c in cases
        if opfilter !== nothing && c["op"] != opfilter
            continue
        end
        total += 1
        got = compute(c)
        d = fieldsDiffer(got, c["expect"])
        if !isempty(d)
            fails += 1
            if fails <= 20
                println("FAIL ", get(c, "id", "?"), " ", c["op"], ": ", d)
                println("  got  ", got)
                println("  want ", c["expect"])
            end
        end
    end
    return fails, total
end

path = length(ARGS) >= 1 ? ARGS[1] : get(ENV, "TWOSCMLTPLIB_VECTORS", DEFAULT_VECTORS)
opfilter = length(ARGS) >= 2 ? ARGS[2] : nothing

doc = YAML.load_file(path)
fails, total = run_vectors(doc["cases"], opfilter)
println("TwosCmpltLib vectors: ", total, " cases, ", fails, " failures (", path, ")")
exit(fails == 0 ? 0 : 1)
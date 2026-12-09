# JULIAFILES_ANALYSIS.md

Analysis of /home/Dropbox/programming/julia/JuliaFiles/ (the old pre-AI Julia code), written
2026-12-09 by Claude (direct reads of inc.jl, Top.jl, DigOsc.jl, And.jl, Register.jl, startup.jl,
InitMod.jl, repl_history + three read-only Explore agents over the rest). Purpose: the input to
building the new fast two's-complement library in this project (/home/Dropbox/programming/julia/
TwosCmpltLib/), compatible with the Python library (CarrySave lib/TwosCmpltLib.py, class TwoCmplt)
and the Swift library (Swift/TwosCmplt Sources/SharedTypes/TwoCmplt.swift, struct TwoCmplt), and
tested by the same vectors: CarrySave tests/twoscmplt_vectors.yaml (3,565 cases, language-neutral
YAML; runners already exist for Python and Swift). Re-read this file instead of re-analyzing.

JuliaFiles is NOT a git repository (no history). 34 MB, 132 .jl files.

## 1. Environment / toolchain

- `julia` resolves through juliaup (~/.juliaup/bin/julia); default channel 1.13.4 (verified).
- **JULIA_BINDIR** (resolved 2026-12-09): defined in /home/martin/.bash_exports line 50. The
  designer updated it to `/home/martin/.juliaup/bin/` — that is the juliaup *shim* dir and breaks
  julia (it loads `$BINDIR/../lib/julia/sys.so`, absent there). With the export removed, the
  juliaup default 1.13.4 runs fine; if an export is wanted, the real bindir is
  `/home/martin/.julia/juliaup/julia-1.13.4+0.x64.linux.gnu/bin` (version-pinned — removing is
  cleaner). The old value (`/home/Dropbox/Downloads/Julia/julia-1.11.2/bin`, incomplete copy) is
  what Claude sessions inherited before the update; in Claude's Bash use `env -u JULIA_BINDIR
  julia ...` until a session picks up the fix. YAML.jl is NOT installed (the vector runner will
  Pkg.add it in the project environment).
- Designer's alias (in ~/.bash_aliases): `jl='julia -L ~/.julia/config/startup.jl'`; that startup
  file auto-Pkg.add's Revise, Debugger, PyPlot, BenchmarkTools, Random, PyCall, Statistics, MAT,
  Printf on every start (copy also sits in JuliaFiles/startup.jl).
- Verified Julia 1.13.4 behaviors used below: `~` IS defined in Base (bitwise complement for
  Ints, ~5 = -6; logical for Bool), so DigOsc.jl's `.~(...)` is fine; tuple-destructuring function
  arguments like `f(x, (a,b))` are a ParseError (old Julia syntax, removed) — this kills
  DigOsc.jl:773's `mkBus(a::Sgnl, (n1a, n2a), b::Sgnl, (n1b, n2b))` at parse time.

## 2. What JuliaFiles is

An event-driven digital-circuit simulator (YAML-defined circuits -> structs -> timed simulation)
plus float DSP analysis apps, a Qt GUI example set, and Julia depot folders. Intended workflow
(from logs/repl_history.jl, last entries 2025-01-07):

    topCirc = yml2Circ("CNTR4", "lib")          # compile circuit YAML (lib/modules/*.yml) to a graph
    tff_inpts = YAML.load(open("cntr4_inpts.yml"))
    simCirc!(topCirc, 24, tff_inpts)            # simulate 24 periods against input changes
    out_vls = getChngs(topCirc, "QP")           # output port transitions

Entry point: SimDrvr.jl (script, no module) `includet`s everything into Main in this order:
Top.jl -> quat_fncts -> Macros -> StckAcirc -> StckScirc -> SimFncts -> ACrcsInclude (the 15 gate
modules, each `using .X` into Main) -> FillStructs -> AddTmLst -> Glbls -> SimCirc (included AND
includet at once — double evaluation, a real bug) -> SimMacros -> lib/Vcd.jl. Gate behaviour
functions (and_, nand_, addr_, updRgstr ...) are resolved by Symbol name from Main via
getfield at init time (circFnDefs.yml maps circuit type -> init/upd function names).

## 3. Canonical versions (what is live vs dead/superseded)

| File | Status |
|---|---|
| Top.jl (module Top) | CANONICAL structs + arithmetic core (Bus has bname/iname/extrnlIndx/circRef/drvCmpt; Dstn with bsRef; lowercase sgmt AND uppercase Sgmt coexist; TmChng 5-field with bsRef; Circ with cCrcs/prnt/ndSvQue/Ref-typed queues) |
| FillStructs.jl (Jan 2025, 1691 ln) | CANONICAL YAML->graph compiler (the only FillStructs SimDrvr loads) |
| inc.jl | older standalone include variant of the core (Bus.name, no cCrcs/prnt); newer than inc2.jl |
| inc2.jl | oldest core variant (Sgmt has single `src` field, no default ctors) |
| DigOsc.jl (1148 ln) | self-contained copy of the core + a DDS (direct digital synthesis) sine example; runs a 4096-point sim at file load; does not parse on Julia 1.13.4 (tuple-destructure mkBus, line 773) |
| FillStructs_6_16_22.jl, fillStructs.jl (Jun 2022) | superseded builds of FillStructs |
| AddIntrnlBss.jl (Dec 2024), addIntrnlBss.jl (Jun 2022) | dead extracts; their code was folded into FillStructs.jl; commented out in SimDrvr.jl:67 |
| StckAcirc.jl, StckScirc.jl | loaded, but SimCirc does not actually use the sorted stacks (dead in practice) |
| StckOutChngs.jl, SndBusChng.jl, macros.jl (lowercase), ACrFns.jl | dead/broken, never included (ACrFns include commented out; its initACrc(::NandTyp) calls initAddr — wrong fn) |
| Filt.jl, Filt_bu.jl, runFilt.jl, LpFlt.jl, LpFlt_bu.jl, simPLL.jl, PlotFFT.jl, pltDat.jl, matIO.jl, TmMlt.jl, quat_fncts.jl | float DSP / math apps (ComplexF64), no fixed-point content; mostly broken (details in section 8) |
| Cmpl.jl, ClaAddr.jl, Pla.jl, Rom.jl, Addr.jl, BusUtils.jl | gate/component modules with some fixed-point content |
| QmlJuliaExamples/, QmlJuliaExamples_/ | Qt-for-Julia GUI examples, duplicate copies; unrelated |
| environments/, logs/, prefs/, registries/, vcdFiles/, juliaTest/ | Julia depot/data folders (logs/repl_history.jl is 159k lines of REPL history); not code |
| LpFlt/ (Project.toml + src), Findpeaks/src/ | proper Julia packages: ECG/filter-bank analysis pipeline; MATLAB-style peak finder. Both have syntax errors (missing comma in findpeaks signature); analysis code, not arithmetic |
| lib/Vcd.jl, lib/vcd_strs.jl | VCD waveform dump from simulator state; idea sound, bugs listed in section 8 |

## 4. The old two's-complement arithmetic core

Lives in Top.jl (canonical; also duplicated in inc.jl and DigOsc.jl). Values are stored as masked
bit patterns in `val::Int64` of the mutable structs `Wr` (wire) and `Rg` (register): fields
`sz::UInt8` (width in bits), `sgn::UInt8` (0 unsigned / 1 signed), `val::Int64`. `Sgnl =
Union{Rg, Wr}`. Globals GlbSz=16, GlbSgn=1 feed GetRg/GetWr.

Functions (Top.jl line numbers approximate; formulas with n = width):

- `cmpl2int(x, n) = (x & ((1<<(n-1))-1)) - (x & (1<<(n-1)))` — decode pattern to signed value.
  Correct for all n >= 1 (verified algebraically; the n=1 case gives (x&0) - (x&1) = -x).
- `int2cmpl(x, n) = x & ((1<<n)-1)` — encode/wrap to pattern. Correct.
- `twos_rg1COmp(val, bits)` — if msb set, val -= 2^bits; same decode as cmpl2int, different form.
- `cmplInvrt(x, n) = (~x) & ((1<<n)-1)` — bitwise NOT masked (NOT negate — this is the one's-complement
  invert used by oneCmpl; the negation variant `int2cmpl(-cmpl2int(x,n), n)` exists commented out
  in DigOsc.jl and as the first (dead) definition in inc.jl — inc.jl defines cmplInvrt TWICE,
  the second wins).
- `cmplAdd(a, b, n) = (cmpl2int(a,n) + cmpl2int(b,n)) & ((1<<n)-1)` — correct wrap-around add.
- `cmplSubt(a, b, n)` — same with minus. Correct.
- `cmplMult(a, b, n) = (cmpl2int(a,n) * cmpl2int(b,n)) >> n` — Q-format multiply (product of the
  signed values, arithmetic right shift by n). Algorithm right; truncation is toward -inf for
  negatives (no rounding); Julia's `>>` on Int is arithmetic, so this works.
- `add2cmpl(a,b)`, `sub2cmpl(a,b)` — hardcoded 16-bit (0xFFFF masks). `mult2cmpl(a,b)` — 16-bit,
  uses `int(...)` (not a Julia function) and float division `x3 / (1<<16)` — broken.
- `slctBts(dat, n1, n2; unsgnd=0)` — `(val >> n2) & ((1<<(n1-n2+1))-1)`, width n1-n2+1. Matches
  CarrySave slctBts(hi, lo) convention (n1 = hi, n2 = lo). Correct.
- `joinBts(wr1, wr2; unsgnd=0)` — `wr1.val << wr2.sz | wr2.val`, width sum. Correct.
- `oneCmpl(cntrl::Wr, datIn::Wr)` — conditional invert: `cntrl.val == 1 ? cmplInvrt : passthrough`.
  The @assert message form is valid Julia. Output sgn forced to 0.
- `addSgnl(a, b)`, `subtSgnl(a, b)` — width = max(a.sz, b.sz) (matches CarrySave "+/- take the
  wider operand's width"), BUT signedness = `a.sgn & b.sgn` (bitwise AND). CarrySave/Swift rule is
  "signed if EITHER operand is signed" (logical OR). **This is a semantic mismatch to fix.**
- `GetVl(sg)` — value accessor: if sgn==1 returns raw val (NO sign extension — suspicious); if
  sgn==0 and msb set, subtracts 2^sz (an "unsigned" value going negative — inverted from what the
  names suggest). Likely wrong; needs re-derivation against the Python/Swift int() semantics.
- `SetVl(sg, val)` — `sg.val = int2cmpl(val, sg.sz)` then `return vl` — **`vl` is undefined**
  (UndefVarError on every call; should return sg).
- `GetRg/GetWr(val)` — build with global GlbSz/GlbSgn; GetWr has `global GlbSz, GlbSz` (GlbSgn
  missing from the global declaration — harmless but wrong).
- `wr2Bus!(wr, bus)`, `w2b(val, bus, nbits=8, sgn=0)`, `bus2Rg!`, `rg2Bus!`, `updRg!` — bus/register
  setters (Top.jl has bus2Rg!/rg2Bus!; inc.jl/DigOsc.jl copies lack them).
- `cnvrtI2Cmpl(x, N)` — ignores both arguments, parses a hardcoded FixedPointNumbers literal
  `0.635Q0f16` — dead/broken.
- Oscillator helpers (`initOsc`, `updOsc`, `plr2Rct`, `updAccum0!`, `updAccum1!`) — coupled-form
  oscillator and phase accumulators on the cmpl* ops; k scaled by hardcoded 2^16 regardless of N;
  updAccum1! carry test `dlt+accm1 >= 0x10` is correct only for the hardcoded 4-bit case.

Gate-side fixed-point users: Cmpl.jl `cmpl_` (masked invert, `out = inv==1 ? (~x)&((1<<n)-1) : x`),
ClaAddr.jl `addr_` (carry-lookahead: G from `val1+val2 > 1<<sz` — wrong for signed operands;
P from `out == (1<<sz)-1`; `(G | P&)` on line 87 is a syntax error), Addr.jl `addr_` (ripple carry
adder on cmplAdd; carry-out test `(val1+val2+cin) >= (1<<sz)` — wrong for negative inputs; bus
width inconsistency nBits vs nBits+1), Pla.jl/Rom.jl (LUT by `lkupTbl[val+1]`, no bounds check).

## 5. Circuit build (FillStructs.jl — canonical)

Pipeline yml2Circ: load module YAMLs (lib/modules/*.yml + circFnDefs.yml) -> initStructs ->
addIOBus/addBus (ports) -> addCrcs (ACirc async gates, SCirc registers, CCrc = loaded child
Circ deepcopy) -> addDsts (for each source Bus, build Dstn[] of every destination) ->
addIntrnlBss (flattened intrnlBss = edge list; deepcopy of ports/subckt outputs) ->
addIntrnlSgs (backfill segment src/dst info — ALL push! lines commented out, so intrnlSgs is
never filled) -> setBsIndxs (propagate indices/src refs) -> initCrFns (bind init/upd fns by
Symbol). compileCirc/loadCirc cache compiled graphs via Serialization (.jlb, mtime-checked).
Known bugs (agent-verified): mkCirc assigns Array{ACirc}[] to fields typed Vector{Ref{ACirc}}
(setfield TypeError); addDsts sCrcs/cCrcs loops use fndIndx(crc, aCrcs) (wrong array);
addIntrnlBss outPrts loop clobbers the intrnl-bus counter with `indx = dst_indx[1]`;
out2PrntIntrnl return type annotation wrong; set_bs_nms inverted bound check; fndIntrnlIndx
`iprt.srcBus` typo (srcBus is a Ref); fndCr calls undefined fndBsNm. Performance: fndIndx/
fndNmInBsArry/getIntBs are O(n) equality/name scans (findall), deepcopy everywhere — the main
slowness; the compile-once flat-index architecture itself is the right speed skeleton.

## 6. Simulation core (SimCirc.jl — 2089 lines, module SimCirc)

Algorithm (agent-verified reading): time-sorted event queues of TmChng {busTyp, indx, val,
chngTm, bsRef}; setup (initialCirc -> initQues zero everything, spcs2TmChngs from YAML TimeSpcs,
insrtClk! clock edges from Per/Duty/Start/Delay); `simCirc!(circ, nmbPers, chngDct)` with
hardcoded per=1000, strtTm=0, endTm=500; per period: async window (load input changes,
prpgtAndSim with UpdAcrc) then a 1-time-unit sync window where clock edges land and registers
update (UpdScrc). `prpgtAndSim` settle loop: collect changed ports/subckt outputs into intrnlQue;
popNxtTmChngs! removes every event at the earliest chngTm; chng2Bs writes onto Buses; prpgtBus
propagates each change to destinations via Dstn (bs2sgval/sg2Bs! segment extract/splice), stacks
destination gates, recurses into child Circs for InPrt dsts, pushes OutPrt changes into outPrtQue;
then drains aCrcsQue (evalGat -> updFn -> diff outputs -> queue changes), sCrcsQue, cCrcsQue;
repeats until intrnlQue empty. Gate output times = circ.simTm + delay (window start, not event
time — delays are effectively relative to the window). Hierarchical recursion via simCr/simCr!/
evalAllQues. Known bugs (agent-verified, selected): `import ..Buf: initACrc` invalid at top level
(line 49); initCirc declares globals that live in SimDrvr's Main scope (dead/broken); several
undefined-variable paths (setInPrts unbounded while-loop, rmInitChngs! no isempty guard,
setChngFld! Meta.parse(str) undefined, setDtss acrc UndefVarError, evalCrcQues evalCir 1-arg
MethodError); stkAll* assign Ref[] (Vector{Ref}) to Vector{Ref{ACirc}} fields (TypeError);
line 1584 copies internal-node changes into inPrtQue (corrupts the input schedule); line 930
push! bypasses sorted insert; inPrt2Sgs typo setSmgt; two struct variants sgmt/Sgmt coexist;
inner duplicated while-block (lines 1631-1671); simCr push/pop asymmetry (unbounded growth);
SimCirc both include'd and includet'd (double evaluation); heavy unused deps (Debugger,
BenchmarkTools, PrettyPrint, Formatting, LoggingExtras) and load side effects (opens log2.txt,
sets global logger) make it un-importable cleanly.

Support files: AddTmLst.jl (sorted event list: insrtLst!/chg2Que! — linear-scan insert, O(n)
memmove; addTmLst! uses bs.intrnlIndx, a field absent from Top.jl's Bus -> runtime error);
SimFncts.jl (bs2TmChng/updBs!/vals2Bs! conversions + logging; exports io before initLogger runs;
suspicious "+1 to chngTm" hack commented 12/26/2024); SimDrvr.jl (~15 YAML-driven test sequences
jkFF/DFF/TFF/CNTR4/DDFS2/cntr3/accumulator; simCirc! called with 2 args where only the 3-arg
method exists -> MethodError; times passed where (nmbPers, chngDct) expected); Glbls.jl
(initial_sim, trace_on flags); ACrcsInclude.jl (includet's the 15 gate modules; `using .Addr`
twice); StckAcirc/StckScirc (sorted stacks with an insert-without-break bug in StckAcirc; dead in
practice); InitMod.jl (duplicate of FillStructs' initCrFns; initCCrFn MethodError; its includet
is commented out).

Gate modules (And.jl, Or.jl, Nand.jl, Nor.jl/Nor_v2.jl, Xor.jl, Inv.jl, Buf.jl, Dly.jl,
Invrtr.jl, Sbtrc.jl/Sbtrctr.jl/Sbtrct.jl, Register.jl, Reg.jl, Rgstr.jl/Regstr.jl/RgstrDiff.jl,
NandN.jl, ClaAddr.jl, Pla.jl, Rom.jl, Cmpl.jl, Addr.jl): each defines initACrc/initX (build the
ACirc/SCirc with named buses) + an update function; evaluation often via `digits(val, base=2,
pad=nbits)` + reduce — allocates a digit array per evaluation (a speed problem); And.jl's and_
reduces with `&` over digits. Register.jl simRg references getInitChngs/tChgs2Bss/setNxInpts/
rmInitChngs/updBs! (defined in SimCirc/SimFncts — load-order coupling).

## 7. DigOsc.jl (DDS example — the best picture of intended fixed-point use)

Self-contained core copy + a two-phase (16-bit coarse + 4-bit fine) phase accumulator, a sine ROM
with a pipelined address register chain (rom0Mem/rom1Mem, 12-bit + 4-bit addresses), oneCmpl sign
control, quadrature (r/q) accumulator pairs, and slct_/slct4_/and_/or_/nor_/nand_/exor_/exnor_/
mkBus/dtctOvr bit-manipulation helpers (slct4_ has `elseif c.val == 3` where s.val is meant, and
indexes x0[4] of a 2-element vector). updA2Sin! wires the sine pipeline; the file RUNS a 4096-
point quadrature simulation at load time and prints 256 lines. Also initOsc/updOsc: coupled-form
oscillator on cmplMult (Q16-scaled k regardless of N). This file is the clearest example of the
fixed-point idioms the new library must express — and of why they must be fixed (hardcoded 16-bit
masks, tuple-destructure mkBus that no longer parses, load-time execution).

## 8. Error themes (for the "fix them when we see them" workflow)

1. Python-isms: `int(x)` (mult2cmpl), `== []`/`== nothing` instead of isempty/isnothing,
   `trunc(Int, ...)`, `len`, f-string-style prints.
2. Invalid Julia syntax on 1.13.4: `import ..Buf: initACrc` from top-level modules (SimCirc.jl:49,
   InitMod.jl:4, Cmpl.jl, ClaAddr.jl, Pla.jl, Rom.jl); tuple-destructuring arguments
   (DigOsc.jl:773 mkBus — ParseError, verified); `(G | P&)` (ClaAddr.jl:87); MATLAB-style
   `y(indx) = 0`, `y /= k` (LpFlt_bu.jl SubSmpl); `Xones;)` stray semicolon (Filt.jl:76/80,
   Filt_bu.jl:80); missing comma in findpeaks signatures (LpFlt pkg, Findpeaks pkg).
3. Undefined variables / wrong fields: SetVl `vl`; wrCmplx `xin` (param is x, copied into
   Filt.jl/runFilt.jl/matIO.jl); StckOutChngs `chngDct`; mkBus `bs.bname` vs `name` (field drift
   between Top.jl and inc.jl copies); GetWr `global GlbSz, GlbSz`.
4. Semantics wrong vs the Python/Swift libraries: addSgnl/subtSgnl signedness AND (should be OR);
   GetVl sign handling inverted; carry/overflow tests `>= (1<<sz)` and `> 1<<sz` on signed
   patterns (ClaAddr, Addr, dtctOvr) — must reinterpret unsigned or shift; updAccum1! hardcoded
   4-bit carry; mult2cmpl float division + int().
5. Performance: mutable structs (Wr/Rg/Bus) box every value; digits()-based gate eval; O(n)
   findall scans; deepcopy in build; global state (GlbSz, rom0Dat); load-time side effects
   (rom0.dat/rom1.dat reads, 4096-point sim, break_on(:error), "Hello from Ken" prints).
6. Version sprawl: three copies of the core (Top.jl/inc.jl/inc2.jl/DigOsc.jl), three of
   FillStructs, two of AddIntrnlBss, duplicate macro definitions (@setTm in 4 places), dead files
   never included (section 3 table).

## 9. What to keep for the new fast library (speed priority)

- **Algorithms that are already correct** (port nearly as-is): cmpl2int, int2cmpl, cmplAdd,
  cmplSubt, cmplMult (Q-format >>n; add optional rounding), slctBts, joinBts, oneCmpl, the
  masked-invert pattern (Cmpl.jl cmpl_), width promotion max(a.sz, b.sz) (fix signedness to OR),
  the Wr/Rg word representation (sz, sgn, val) as the layout idea.
- **Architecture to copy**: FillStructs' compile-once flat indexed graph (resolve names/connections
  at build time, run on integer indices) — but with Dict{String,Int} name lookup instead of
  findall scans, and no deepcopy; AddTmLst's time-ordered event list — but as a bucket queue/heap.
- **Speed direction for the library itself** (to decide in the plan): immutable isbits type or
  plain Int64 pattern + runtime width (avoid mutable-struct boxing; consider Val/compile-time
  widths for hot paths); no FixedPointNumbers dependency (it is only used for one dead literal);
  arithmetic on Int64/UInt64 with masks, `>>` arithmetic shift (Julia's is arithmetic on signed
  Int — verified behavior needed for cmplMult); flags ovflw/crry/zero computed like CarrySave.
- **Semantics to match exactly** (the cross-library contract): value stored as masked bit pattern;
  +/- take the wider operand's width; result signed if EITHER operand is signed; * and multN give
  na+nb of the signed values; << never widens; >> arithmetic on the signed value; flags ovflw
  (exact result does not fit), crry (carry out of top bit, 1 = no borrow for +/-), zero (computed);
  CSA primitives return (sum, carry) with carry shifted; division/modulo by zero behavior per
  library (Swift precondition, Python raises, Julia: define explicitly).
- **Testing**: the same vectors — /home/Dropbox/programming/Python/CarrySave/tests/
  twoscmplt_vectors.yaml (3,565 cases: 40 seeded random per op + deterministic edge set per op,
  seed 20261209; operands {v, n, s} with v the masked bit pattern; expect {v,n,s,o,c,z}, pair
  {p:[r0,r1]}, or scalar {x}). The Julia runner decodes the same fields and compares field by
  field, like tests/test_twoscmplt_vectors.py (Python) and Sources/TwosCmpltVectors/main.swift
  (Swift). mod/fmod by 0 are excluded from the vectors.

## 10. Open questions for the library design (next step)

1. Type design: one immutable TwoCmplt type (val::Int64, nbits, signed, flags) vs plain-function
   API over (pattern::Int64, nbits::Int, signed::Bool) tuples — speed vs usability; the Python/
   Swift libraries are object-oriented, Julia idiom favors functions + isbits.
2. Width handling: runtime Int (flexible, matches the vectors) vs compile-time Val widths (fast
   loops) — probably both (a fast core + a flexible wrapper).
3. Flags: computed properties (zero) vs stored (ovflw/crry set by the producing op) — must match
   CarrySave's flag semantics for the vectors to pass.
4. Which old functions to port verbatim-with-fixes vs rewrite (section 9 list).
5. Package layout: a new TwosCmpltLib project (this directory) with Project.toml; whether the
   future Julia circuit simulator will `using` it (the SimCirc/Wr/Rg world) or stay separate.
# ArchSim-style CLI for the Julia port of CarrySave's Struct (lib/arch_netlist.py).
#
#   julia --project=archsim archsim/run.jl REQ.json OUT.txt   (run from the TwosCmpltLib root)
#   julia --project=archsim archsim/run.jl --models           (list the model names)
#
# The request/response format follows ArchSimRun.swift (Swift) and lib/swift_struct.py (CarrySave):
# JSON request in, net names + one line of hex values per period out.
using ArchStruct

a = ARGS
if length(a) == 1 && a[1] == "--models"
    println(join(ArchStruct.modelNames(), " "))
    exit(0)
end
if length(a) != 2
    println("usage: run.jl REQ.json OUT.txt  (or --models)")
    exit(2)
end
ArchStruct.runRequest(a[1], a[2])
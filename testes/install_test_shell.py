from pathlib import Path
import sys
path=Path(sys.argv[1])/"vm/shell/shell.cpp"
orig=path.read_text()
if "TestBind(rt);" not in orig:
    idx=orig.index("static cell_t AssertEq")
    orig=orig[:idx]+Path(__file__).with_name("bindings.cpp").read_text()+"\n"+orig[idx:]
    orig=orig.replace('BindNative(rt, "print", Print);','TestBind(rt);\n  BindNative(rt, "print", Print);')
    path.write_text(orig)

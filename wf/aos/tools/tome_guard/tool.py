#!/usr/bin/env python3
"""ToME 受限入口；安裝時須設定各席私有 TOME_GUARD_ROOT。"""
# ---- setup: find the aos package (keep these lines as they are) ----
import os, sys
sys.dont_write_bytecode = True
_d = os.path.dirname(os.path.realpath(__file__))
_found = [_d]
if os.environ.get("AOS_HOME"):
    _found.append(os.path.join(os.environ["AOS_HOME"], "lib"))
sys.path[:0] = _found
try:
    from aos.py import fn
except ModuleNotFoundError as _e:
    if _e.name != "aos":
        raise
    if os.environ.get("AOS_HOME"):
        _line = "%s: error: ModuleMissing %s not found (under $AOS_HOME/lib, or next to tool.py)\n" % (os.path.basename(_found[0]), _e.name)
    else:
        _line = "%s: error: HomeMissing AOS_HOME is not set (set it, or copy the %s package folder next to tool.py)\n" % (os.path.basename(_found[0]), _e.name)
    sys.stderr.write(_line)
    sys.stdout.write(_line)
    sys.exit(1)
# ---- your tool: change the lines below ----


@fn.tool(description='透過受限啟動器執行 ToME lint、verify 或 playtest。Example: {"operation":"help","args":[]}', meta={"side_effect": True, "timeout_ms": 0, "idempotent": False, "deterministic": False, "parallel": False, "interrupt": "unsafe", "arbitrary_exec": True, "cost": {"time_ms": 300000}})
def tome_guard(operation: str, args: list[str]) -> dict:
    """執行受限 ToME 指令並回傳退出碼、文字與 log 路徑。

    Args:
      operation: help、lint、verify 或 playtest
      args: 指令參數陣列，不經 shell 展開；do 可經 Lua console 執行任意程式，非沙箱
    """
    import os
    import pathlib
    import subprocess

    if operation not in ("help", "lint", "verify", "playtest"):
        raise ValueError("不允許的 operation")
    if not all(isinstance(arg, str) for arg in args):
        raise ValueError("args 必須是字串陣列")
    root = pathlib.Path(__file__).resolve().parents[4]
    env = {key: value for key, value in os.environ.items()
           if key in ("HOME", "USER", "LOGNAME", "XDG_RUNTIME_DIR", "DBUS_SESSION_BUS_ADDRESS")}
    env["PATH"] = "/usr/local/bin:/usr/bin:/bin"
    guard_root = os.environ.get("TOME_GUARD_ROOT")
    if not guard_root and operation != "help":
        raise ValueError("部署時必須設定各席私有 TOME_GUARD_ROOT，拒絕共用預設值")
    if guard_root:
        env["TOME_GUARD_ROOT"] = guard_root
    command = ["bash", str(root / "tools/guarded.sh")]
    command += ["--help"] if operation == "help" else [operation, *args]
    result = subprocess.run(command, cwd=root, env=env, text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return {"exit_code": result.returncode, "output": result.stdout}


fn.main(tome_guard)

import json, queue, sys
from jupyter_client.manager import start_new_kernel
path = sys.argv[1]
nb = json.load(open(path))
kname = nb["metadata"]["kernelspec"]["name"]
km, kc = start_new_kernel(kernel_name=kname, startup_timeout=180)
hubo_error = False
for i, cell in enumerate(nb["cells"], 1):
    src = cell["source"]
    code = "".join(src) if isinstance(src, list) else src
    msg_id = kc.execute(code)
    print(f"--- celda {i} ---", flush=True)
    err_text = ""
    while True:
        try:
            m = kc.get_iopub_msg(timeout=300)
        except queue.Empty:
            print("TIMEOUT"); hubo_error = True; break
        if m["parent_header"].get("msg_id") != msg_id:
            continue
        t, c = m["msg_type"], m["content"]
        if t == "stream":
            if c["name"] == "stdout": print(c["text"], end="", flush=True)
            else: err_text += c["text"]
        elif t in ("execute_result", "display_data"):
            print(c["data"].get("text/plain", ""))
        elif t == "error":
            hubo_error = True
            print("ERROR:", c.get("ename"), "-", str(c.get("evalue"))[:600])
        elif t == "status" and c["execution_state"] == "idle":
            break
    if hubo_error:
        if err_text: print("STDERR (inicio):", err_text[:900])
        break
kc.stop_channels(); km.shutdown_kernel(now=True)
print("RESULTADO:", "CON ERRORES" if hubo_error else "OK")

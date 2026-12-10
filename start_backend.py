"""
Script peluncur backend Carein FastAPI
Otomatis mendeteksi IP lokal, mengaktifkan ADB reverse untuk HP USB, dan menjalankan server.
"""

import os
import socket
import subprocess
import sys

def get_local_ips():
    ips = []
    try:
        # Hubungkan dummy socket untuk mendeteksi interface keluar utama
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        primary_ip = s.getsockname()[0]
        s.close()
        ips.append(primary_ip)
    except Exception:
        pass

    try:
        hostname = socket.gethostname()
        for ip in socket.gethostbyname_ex(hostname)[2]:
            if not ip.startswith("127.") and ip not in ips:
                ips.append(ip)
    except Exception:
        pass

    return ips

def _find_adb():
    import shutil
    adb_in_path = shutil.which("adb")
    if adb_in_path:
        return adb_in_path
    local_app_data = os.environ.get("LOCALAPPDATA", "")
    sdk_adb = os.path.join(local_app_data, "Android", "Sdk", "platform-tools", "adb.exe")
    if os.path.exists(sdk_adb):
        return sdk_adb
    return "adb"

def try_adb_reverse(port=8000):
    try:
        adb_cmd = _find_adb()
        result = subprocess.run(
            [adb_cmd, "reverse", f"tcp:{port}", f"tcp:{port}"],
            capture_output=True,
            text=True,
            timeout=3
        )
        if result.returncode == 0:
            print(f"[ADB] ✅ Berhasil reverse port {port} ke HP Android (USB).")
        else:
            print("[ADB] ℹ️ Tidak ada perangkat USB Android terhubung (atau ADB belum terinstall).")
    except Exception:
        pass

def main():
    print("=" * 60)
    print(" 🚀 MEMULAI SERVER BACKEND CAREIN (AI SKIN ANALYSIS)")
    print("=" * 60)

    port = 8000
    try_adb_reverse(port)

    local_ips = get_local_ips()
    print("\nAlamat akses backend:")
    print(f" • Komputer / Web       : http://127.0.0.1:{port}")
    print(f" • Android Emulator     : http://10.0.2.2:{port}")
    for ip in local_ips:
        print(f" • HP Android (Wi-Fi)   : http://{ip}:{port}")
    print("-" * 60)

    # Tambahkan direktori backend ke sys.path
    backend_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), "backend")
    sys.path.insert(0, backend_dir)

    try:
        import uvicorn
        uvicorn.run("main:app", host="0.0.0.0", port=port, reload=True, app_dir=backend_dir)
    except KeyboardInterrupt:
        print("\n[Carein] Server dihentikan.")
    except Exception as e:
        print(f"\n[Error] Gagal menjalankan server: {e}")

if __name__ == "__main__":
    main()

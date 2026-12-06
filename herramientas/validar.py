#!/usr/bin/env python3
"""Ejecuta los seis scripts y las pruebas con sqlcmd; se detiene al primer error.

Requiere una instancia de pruebas SIN la base electrotech.
No elimina bases ni crea contenedores. La contraseña no se imprime ni se guarda.
"""
import argparse
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ["01_ddl.sql", "02_datos.sql", "03_consultas.sql", "04_objetos.sql",
           "05_seguridad.sql", "06_indices.sql", "pruebas/verificar.sql"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--container", help="Contenedor SQL Server con MSSQL_SA_PASSWORD o SA_PASSWORD definido")
    parser.add_argument("--server", default="localhost", help="Servidor para sqlcmd instalado localmente")
    parser.add_argument("--user", default="sa", help="Usuario local; contraseña mediante SQLCMDPASSWORD")
    parser.add_argument("--log", default=str(ROOT / "docs" / "validacion.log"))
    args = parser.parse_args()
    if args.container:
        command = ["docker", "exec", "-i", args.container, "sh", "-c",
                   'SQLCMDPASSWORD="${MSSQL_SA_PASSWORD:-$SA_PASSWORD}" /opt/mssql-tools18/bin/sqlcmd '
                   '-S localhost -U sa -C -b -r 1 -w 200 -y 0']
    else:
        if not os.environ.get("SQLCMDPASSWORD"):
            parser.error("Defina SQLCMDPASSWORD; no pase la contraseña como argumento.")
        command = ["sqlcmd", "-S", args.server, "-U", args.user, "-C", "-b", "-r", "1", "-w", "200", "-y", "0"]

    def run(sql):
        return subprocess.run(command, input=sql.encode("utf-8"), stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT, timeout=120)

    check = run("USE master; IF DB_ID(N'electrotech') IS NOT NULL "
                "THROW 51900, N'Use una instancia nueva: electrotech ya existe.', 1;\nGO\n"
                "SELECT @@VERSION;\nGO\n")
    if check.returncode:
        print(check.stdout.decode("utf-8", errors="replace"))
        return check.returncode
    log_path = Path(args.log)
    log_path.parent.mkdir(parents=True, exist_ok=True)
    with log_path.open("wb") as log:
        log.write(check.stdout)
        for name in SCRIPTS:
            result = run((ROOT / name).read_text(encoding="utf-8"))
            log.write(("\n===== " + name + " =====\n").encode())
            log.write(result.stdout)
            print(f"{'OK' if result.returncode == 0 else 'ERROR'} {name}", flush=True)
            if result.returncode:
                print(result.stdout.decode("utf-8", errors="replace"))
                return result.returncode
    print(f"Validación completa. Evidencia: {log_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

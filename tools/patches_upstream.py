#!/usr/bin/env python3
"""Aplica os patches que o próprio LibertyRecomp exige nas dependências dele.

O LibertyRecomp guarda esses patches em cmake/dependency-patches/ com um
manifest.json (SHA-256 de cada arquivo antes e depois). O setup_repo.py dele
baixa TODAS as dependências (LLVM, toolchain de PS4, Switch...), o que não
serve aqui. Este script faz só a parte dos patches, e só para as dependências
que o tools/setup.sh baixou. Não executa nada do LibertyRecomp.

Uso: patches_upstream.py <pasta-do-LibertyRecomp>
"""
import hashlib
import json
import subprocess
import sys
from pathlib import Path


def sha256(p: Path) -> str:
    if not p.exists():
        return "absent"
    return hashlib.sha256(p.read_bytes()).hexdigest()


def main() -> int:
    raiz = Path(sys.argv[1]).resolve()
    pasta = raiz / "cmake" / "dependency-patches"
    manifesto = json.loads((pasta / "manifest.json").read_text())
    erros = 0
    for dep in manifesto["dependencies"]:
        alvo = raiz / dep["path"]
        if not (alvo / ".git").exists():
            print(f"pulado (não baixado): {dep['name']}")
            continue
        patch = pasta / dep["patch"]
        if sha256(patch) != dep["sha256"]:
            print(f"ERRO: SHA-256 do patch não confere: {patch}")
            erros += 1
            continue
        antes = all(sha256(alvo / f["path"]) == f["before_sha256"] for f in dep["files"])
        depois = all(sha256(alvo / f["path"]) == f["after_sha256"] for f in dep["files"])
        if depois:
            print(f"já aplicado: {dep['name']}")
            continue
        if not antes:
            print(f"ERRO: {dep['name']} tem mudanças que não são nem o original nem o patch")
            erros += 1
            continue
        subprocess.run(["git", "-C", str(alvo), "apply", "--ignore-space-change", str(patch)], check=True)
        if not all(sha256(alvo / f["path"]) == f["after_sha256"] for f in dep["files"]):
            print(f"ERRO: resultado do patch não confere: {dep['name']}")
            erros += 1
            continue
        print(f"aplicado: {dep['name']} ({dep['patch']})")
    return 1 if erros else 0


if __name__ == "__main__":
    sys.exit(main())

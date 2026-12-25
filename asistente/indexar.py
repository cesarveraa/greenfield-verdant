"""Sube a Pinecone los documentos de una carpeta (.md, .txt y .pdf).

Uso: python indexar.py [carpeta]
"""

import hashlib
import sys
from pathlib import Path


def leer(ruta):
    if ruta.suffix == ".pdf":
        from pypdf import PdfReader

        return "\n\n".join(p.extract_text() or "" for p in PdfReader(ruta).pages)
    return ruta.read_text(encoding="utf-8")


def fragmentar(texto, maximo=600):
    """Une párrafos hasta el máximo y corta por palabras los más largos."""
    fragmentos, actual = [], ""
    for parrafo in filter(None, (" ".join(p.split()) for p in texto.split("\n\n"))):
        for pieza in _cortar(parrafo, maximo):
            if actual and len(actual) + len(pieza) + 1 > maximo:
                fragmentos.append(actual)
                actual = ""
            actual = f"{actual} {pieza}".strip()
    return [*fragmentos, actual] if actual else fragmentos


def _cortar(parrafo, maximo):
    linea = ""
    for palabra in parrafo.split():
        if linea and len(linea) + len(palabra) + 1 > maximo:
            yield linea
            linea = ""
        linea = f"{linea} {palabra}".strip()
    yield linea


def main(carpeta):
    from pinecone import ServerlessSpec

    from servicios import DIMENSION, INDICE, codificador, pinecone

    documentos = [
        (ruta.name, texto)
        for ruta in sorted(Path(carpeta).rglob("*"))
        if ruta.suffix in {".md", ".txt", ".pdf"}
        for texto in fragmentar(leer(ruta))
    ]
    if not documentos:
        sys.exit(f"No hay documentos en {carpeta}")

    cliente = pinecone()
    if not cliente.has_index(INDICE):
        cliente.create_index(
            name=INDICE,
            dimension=DIMENSION,
            metric="cosine",
            spec=ServerlessSpec(cloud="aws", region="us-east-1"),
        )
    vectores = codificador().encode([texto for _, texto in documentos])
    # El identificador sale del contenido: volver a indexar no crea duplicados.
    registros = [
        {
            "id": hashlib.sha256(f"{nombre}\n{texto}".encode()).hexdigest(),
            "values": vector.tolist(),
            "metadata": {"text": texto, "source": nombre},
        }
        for (nombre, texto), vector in zip(documentos, vectores)
    ]
    indice = cliente.Index(INDICE)
    for i in range(0, len(registros), 100):
        indice.upsert(vectors=registros[i : i + 100])
    print(f"{len(registros)} fragmentos indexados en {INDICE}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).parent / "conocimiento")

"""Conexiones con Pinecone (documentos) y SambaNova (modelo Llama)."""

import os

INDICE = os.environ.get("PINECONE_INDEX", "agriculture-index")
MODELO = os.environ.get("LLAMA_MODEL", "Meta-Llama-3.3-70B-Instruct")
EMBEDDINGS = "all-MiniLM-L6-v2"
DIMENSION = 384


def codificador():
    from sentence_transformers import SentenceTransformer

    return SentenceTransformer(EMBEDDINGS)


def pinecone():
    from pinecone import Pinecone

    return Pinecone(api_key=os.environ["PINECONE_API_KEY"])


class Buscador:
    """Recupera los fragmentos más parecidos a la pregunta."""

    def __init__(self):
        self._codificador = codificador()
        self._indice = pinecone().Index(INDICE)

    def buscar(self, texto, cantidad=5):
        resultado = self._indice.query(
            vector=self._codificador.encode(texto).tolist(),
            top_k=cantidad,
            include_metadata=True,
        )
        return [m["metadata"]["text"] for m in resultado["matches"]]


class Llama:
    def __init__(self):
        from openai import OpenAI

        self._cliente = OpenAI(
            api_key=os.environ["SAMBANOVA_API_KEY"],
            base_url="https://api.sambanova.ai/v1",
            timeout=45,
        )

    def responder(self, mensajes):
        respuesta = self._cliente.chat.completions.create(
            model=MODELO, messages=mensajes, temperature=0.1, top_p=0.1
        )
        return respuesta.choices[0].message.content

# Greenfield Verdant

[![Pruebas](https://github.com/cesarveraa/greenfield-verdant/actions/workflows/pruebas.yml/badge.svg)](https://github.com/cesarveraa/greenfield-verdant/actions/workflows/pruebas.yml)

App Android para agricultores: dibujas tu parcela en el mapa y la app estima sus riesgos de sequía, inundación e incendio con datos satelitales de la NASA. También sugiere cultivos, reconoce enfermedades de las plantas en una foto y responde preguntas con un asistente basado en Llama.

🏆 **3.er lugar en Llama Impact Pan-LATAM**, hackathon de Lablab.ai y Meta (diciembre de 2024). Después el equipo pasó por la incubadora de Lablab.ai.

| Riesgos de un área | Asistente | Focos de calor |
| :---: | :---: | :---: |
| ![Resultados de un área](docs/capturas/area.jpg) | ![Conversación con el asistente](docs/capturas/asistente.jpg) | ![Mapa de focos de calor](docs/capturas/focos.jpg) |

*Capturas de la demo de la hackathon. La versión de este repositorio cambió la interfaz.*

## Estado

Es un **prototipo de hackathon**, actualizado y ordenado para publicarlo. No está en ninguna tienda ni tiene servidores activos: para usarlo hay que levantar los servicios y poner claves propias.

- Las pruebas automáticas cubren la preparación de los datos, la interpretación de los modelos, la API y el asistente.
- El APK compila y los seis modelos se probaron en un emulador de Android con datos reales de la NASA.
- Falta probar la app completa con Firebase, Google Maps, focos de calor y el asistente configurados con claves reales.

## Qué hace

- **Áreas:** se marca la parcela en el mapa y se guarda con su superficie y sus riesgos.
- **Riesgos:** cuatro modelos usan el clima de los últimos 30 días y la lluvia de los últimos 12 meses.
- **Cultivos:** ordena 22 cultivos por afinidad con el clima del lugar.
- **Enfermedades:** clasifica la foto de una hoja entre 38 opciones de 14 plantas. Funciona en el teléfono, sin enviar la foto al modelo por internet.
- **Focos de calor:** muestra lo que detectaron los satélites en los últimos dos días, en 15 km a la redonda.
- **Asistente:** conoce los datos del área o de la planta y busca en los documentos que se le carguen.

## Cómo está hecho

```mermaid
flowchart LR
    App["app/<br>Flutter"] --> API["api/<br>Flask + scikit-learn"]
    App --> Asis["asistente/<br>FastAPI"]
    App --> NASA["NASA POWER y FIRMS"]
    App --> FB["Firebase<br>cuentas y datos"]
    App --> Img["ImgBB<br>fotos"]
    App -.- TF["Modelos TFLite<br>en el teléfono"]
    Asis --> Pine["Pinecone<br>documentos"]
    Asis --> Llama["Llama 3.3 70B<br>SambaNova"]
```

| Carpeta | Contenido |
| --- | --- |
| [`app/`](app) | App Flutter para Android, con los modelos de incendio, inundación, enfermedades y tipo de cultivo |
| [`api/`](api) | Modelos de sequía y de cultivos recomendados |
| [`asistente/`](asistente) | Búsqueda en documentos (RAG) y conversación con Llama |
| [`firestore.rules`](firestore.rules) | Reglas para que cada usuario acceda solo a lo suyo |

## Límites de los modelos

Se entrenaron en poco tiempo y con datos públicos que no son de Bolivia. **No deben usarse para tomar decisiones reales.**

| Modelo | Qué devuelve | Lo que hay que saber |
| --- | --- | --- |
| Sequía | Nivel de 0 a 5 | Es débil: en las pruebas con clima real, su nivel más probable rondó el 21 %, y el azar daría 17 %. La app muestra esa confianza. |
| Inundación | Probabilidad | Casi siempre responde cerca de 0 o de 1. En época de lluvias marca riesgo alto en lugares muy distintos. |
| Incendio | Hectáreas que podrían quemarse | No dice qué tan probable es un incendio. A veces da valores negativos, que se muestran como 0. |
| Cultivos | Afinidad de 22 cultivos | No mide el suelo: supone valores fijos de nitrógeno, fósforo, potasio y pH. |
| Enfermedades | Una de 38 clases | Siempre elige una, aunque la foto no sea de una planta que conozca. |
| Tipo de cultivo | Una de 5 clases | Solo yute, maíz, arroz, caña y trigo. |

## Qué se agregó en esta versión

- **Clima reciente:** usa los datos de la NASA de los últimos 30 días y descarta los días sin medición.
- **Riesgos y cultivos:** cada riesgo se muestra con su nivel y los cultivos salen ordenados por afinidad.
- **Focos de calor al día:** el mapa muestra los últimos dos días.
- **Galería personal:** cada usuario ve solo sus fotos.
- **Configuración aparte:** las claves se ponen en archivos propios y la del modelo Llama queda solo en el servidor.
- **Pruebas automáticas** para la app, la API y el asistente, que se ejecutan con cada cambio.
- **Interfaz renovada** y documentación para ejecutar cada parte.

## Cómo ejecutarlo

### API

```bash
cd api
python3.11 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python app.py            # http://localhost:5000
```

### Asistente

Necesita claves de [Pinecone](https://www.pinecone.io) y [SambaNova](https://cloud.sambanova.ai).

```bash
cd asistente
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env     # completar las claves
set -a; source .env; set +a
python indexar.py        # sube los documentos de conocimiento/
uvicorn app:app --port 8000
```

`conocimiento/` trae un texto corto de ejemplo. Para usarlo en serio hay que poner documentos propios que se puedan usar legalmente (`.md`, `.txt` o `.pdf`). Antes de publicar el servicio en internet hay que agregarle autenticación y un límite de uso.

### App

Necesita Flutter estable y un proyecto de Firebase con acceso por correo y Firestore.

1. Copia `app/config.example.json` como `app/config.json` y complétalo. La clave de focos de calor se pide gratis en [NASA FIRMS](https://firms.modaps.eosdis.nasa.gov/api/map_key/) y la de fotos en [ImgBB](https://api.imgbb.com).
2. Agrega tu clave de Google Maps en `app/android/local.properties`: `MAPS_API_KEY=...`
3. Publica `firestore.rules` en tu proyecto de Firebase.
4. Ejecuta:

```bash
cd app
flutter run --dart-define-from-file=config.json
```

`10.0.2.2` es tu computadora vista desde el emulador. Con un teléfono, usa la IP de tu computadora en la red local. Fuera de pruebas, los servicios deben usar `https://`.

Lo que va en `config.json` queda dentro del APK. Restringe esas claves en la consola de cada servicio.

### Pruebas

```bash
cd api && pytest
cd asistente && pytest      # pip install httpx pytest
cd app && flutter test
```

## Equipo

Estudiantes de la Universidad Católica Boliviana:

- **Jhulianna Tarqui**, CEO. Diseñó la interfaz y la experiencia de usuario (UI/UX).
- **Christian Mendoza**, CTO. Desarrolló la mayor parte de la app original.
- **Cesar Vera**, CFO. Desarrolló la API de predicción y el asistente, y preparó esta versión.

## Contacto

[LinkedIn](https://www.linkedin.com/in/cesar-mateo-vera) · cesar.vera.andrade@gmail.com

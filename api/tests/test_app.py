import pytest

from app import app

client = app.test_client()

# Muestras típicas de cada cultivo: N, P, K, temperatura, humedad, pH, lluvia.
CROPS = {
    "rice": [90, 42, 43, 20.9, 82, 6.5, 202.9],
    "maize": [71, 54, 16, 22.6, 63.7, 5.7, 87.8],
    "coffee": [91, 21, 26, 26.3, 57.4, 7.3, 191.7],
    "mango": [2, 40, 27, 29.7, 47.5, 5.95, 90.1],
    "chickpea": [40, 72, 77, 17.0, 17.0, 7.5, 88.6],
}


@pytest.mark.parametrize("crop, values", CROPS.items())
def test_crop(crop, values):
    result = client.post("/predecirCrop", json={"input": values}).get_json()
    assert max(result, key=result.get) == crop
    assert sum(result.values()) == pytest.approx(1)


def test_drought():
    result = client.post("/predecirDrought", json={"input": [1] * 18}).get_json()
    assert set(result) == {"0", "1", "2", "3", "4", "5"}
    assert sum(result.values()) == pytest.approx(1)


@pytest.mark.parametrize(
    "body", [{}, [], {"input": [1, 2]}, {"input": "x"}, {"input": [None] * 7}]
)
def test_bad_input(body):
    assert client.post("/predecirCrop", json=body).status_code == 400

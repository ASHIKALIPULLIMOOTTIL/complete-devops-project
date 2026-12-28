from app import app

client = app.test_client()


def test_home():
    assert client.get("/").status_code == 200


def test_health():
    assert client.get("/health").get_json() == {"status": "healthy"}


def test_version():
    assert "version" in client.get("/version").get_json()

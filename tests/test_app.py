import pytest
from unittest.mock import patch


@pytest.fixture
def client():
    import app as flask_app
    flask_app.app.config["TESTING"] = True
    flask_app.app.config["SECRET_KEY"] = "test-secret"
    with flask_app.app.test_client() as c:
        yield c


def test_index_returns_200(client):
    with patch("app.current_user", return_value=None):
        with patch("app.query") as mq:
            mq.side_effect = [{"cnt": 0}, [], [], []]
            resp = client.get("/")
    assert resp.status_code == 200
    assert b"GRB Music" in resp.data


def test_search_uses_safe_query(client):
    with patch("app.current_user", return_value=None):
        with patch("app.query", return_value=[]):
            resp = client.get("/search?q=test")
    assert resp.status_code == 200

    import app as flask_app, inspect
    source = inspect.getsource(flask_app.search)
    assert "ILIKE %s" in source

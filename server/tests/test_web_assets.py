import pytest


@pytest.mark.parametrize("path", ["/sw.js", "/js/ui.js", "/app.css", "/teacher/teacher.js"])
def test_mutable_web_assets_bypass_http_caches(client, path):
    response = client.get(path)

    assert response.status_code == 200
    assert response.headers["Cache-Control"] == "no-store"

import orchard


def test_version_is_exposed() -> None:
    assert isinstance(orchard.__version__, str)
    assert orchard.__version__.count(".") == 2

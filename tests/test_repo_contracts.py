"""Repository-level contracts that keep docs, manifests and deploy units honest."""

from __future__ import annotations

import re
import tomllib
from pathlib import Path

import pytest
import yaml

ROOT = Path(__file__).resolve().parent.parent
SERVICE = ROOT / "deploy" / "systemd" / "multitenant-elt.service"


def _read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def _unit_option(text: str, key: str) -> str | None:
    match = re.search(rf"^{key}=(.+)$", text, re.MULTILINE)
    return match.group(1).strip() if match else None


def test_runtime_dependencies_are_exact_pins():
    deps = tomllib.loads(_read("pyproject.toml"))["project"]["dependencies"]
    loose = [d for d in deps if "==" not in d]
    assert loose == []


@pytest.mark.parametrize("path", ["README.md", "pyproject.toml", "Dockerfile"])
def test_unimplemented_clickhouse_is_only_mentioned_as_planned(path):
    lines = [ln for ln in _read(path).splitlines() if "clickhouse" in ln.lower()]
    assert [ln for ln in lines if "planned" not in ln.lower()] == []


@pytest.mark.parametrize("path", ["README.md", "pyproject.toml", "Dockerfile"])
def test_pydantic_is_not_claimed_as_project_contract(path):
    # Pydantic only arrives transitively through dbt Core; client contracts are plain Python.
    assert not re.search(r"pydantic[- ](contracts?|compatible)", _read(path), re.IGNORECASE)


def test_package_description_matches_image_label():
    description = tomllib.loads(_read("pyproject.toml"))["project"]["description"]
    assert f'org.opencontainers.image.description="{description}"' in _read("Dockerfile")


def test_service_triggers_failure_unit_that_exists():
    target = _unit_option(SERVICE.read_text(encoding="utf-8"), "OnFailure")
    assert target is not None
    assert (SERVICE.parent / target).is_file()


def test_service_image_tag_matches_production_compose():
    compose = yaml.safe_load(_read("deploy/compose.prod.yaml"))
    tag = compose["services"]["pipeline"]["image"].split(":", 1)[1].split("@", 1)[0]
    assert f"ghcr.io/developmi/multitenant-elt:{tag} " in SERVICE.read_text(encoding="utf-8")

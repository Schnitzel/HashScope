"""Stratum message models."""

from typing import Any

from pydantic import BaseModel


class StratumMessage(BaseModel):
    """Stratum v1 JSON-RPC message."""

    id: int | str | None = None
    method: str | None = None
    params: list[Any] | dict[str, Any] | None = None
    result: Any | None = None
    error: Any | None = None


class ParsedMessage(BaseModel):
    """Result of parsing a raw message."""

    success: bool
    message: StratumMessage | None = None
    error: str | None = None
    raw_data: str

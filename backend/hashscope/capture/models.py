"""Capture message models."""

from datetime import datetime
from enum import Enum
from typing import Any

from pydantic import BaseModel


class MessageDirection(str, Enum):
    """Direction of message flow."""
    MINER_TO_POOL = "miner_to_pool"
    POOL_TO_MINER = "pool_to_miner"
    HASHSCOPE_TO_POOL = "hashscope_to_pool"  # Replay for debugging


class CapturedMessage(BaseModel):
    """A captured message with all metadata."""

    id: str
    ts_recv: datetime
    ts_fwd: datetime | None = None
    direction: MessageDirection
    session_id: str
    peer: str
    raw: str  # base64 or hex string
    decoded: dict[str, Any] | None = None
    parse_error: str | None = None
    size_bytes: int

    # Request/Response pairing
    jsonrpc_id: int | str | None = None  # The JSON-RPC id field
    is_request: bool = False  # Has method field
    is_response: bool = False  # Has result or error field
    paired_message_id: str | None = None  # ID of the paired request/response

    # Response data (for paired display)
    response: dict[str, Any] | None = None  # The paired response message
    response_ts_recv: datetime | None = None
    response_raw: str | None = None
    latency_ms: float | None = None  # Response latency in milliseconds

    class Config:
        json_encoders = {
            datetime: lambda v: v.isoformat(),
        }

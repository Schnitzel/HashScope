"""Nostr protocol integration for HashScope."""

from .client import NostrClient
from .constants import KIND_SHARE_EVENT, KIND_TELEMETRY_EVENT, TAG_HASHSCOPE, TAG_SCHEMA
from .schemas import PoolInfo, ShareEvent, Stats, StratumData, TelemetryEvent

__all__ = [
    "KIND_SHARE_EVENT",
    "KIND_TELEMETRY_EVENT",
    "TAG_HASHSCOPE",
    "TAG_SCHEMA",
    "ShareEvent",
    "TelemetryEvent",
    "PoolInfo",
    "StratumData",
    "Stats",
    "NostrClient",
]
